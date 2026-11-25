import 'dart:async';
import 'dart:math';

import '../domain/acceso.dart';
import '../domain/entidades.dart';
import '../domain/nombre_usuario.dart';
import '../domain/repositorios.dart';
import '../domain/servicios.dart';
import '../errors/falla.dart';
import 'convertidores.dart';
import 'credencial.dart';

/// Preferencias donde vive la cuenta. La contraseña y el código de recuperación
/// se guardan solo como [Credencial] (hash lento con sal), nunca en claro.
const String clavePreferenciaUsuario = 'cuenta.usuario';
const String clavePreferenciaContrasena = 'cuenta.contrasena';
const String clavePreferenciaRecuperacion = 'cuenta.recuperacion';
const String clavePreferenciaFallos = 'acceso.fallos';
const String clavePreferenciaEspera = 'acceso.espera_hasta';

/// La cuenta local: usuario, contraseña verificada con un hash lento, código de
/// recuperación y bloqueo progresivo tras equivocarse.
///
/// Qué protege y qué no: la contraseña decide quién **abre la app** (nadie que
/// tome el teléfono ve las estadísticas sin ella) y nunca se guarda en claro.
/// Los datos del equipo siguen en la base de datos del teléfono sin cifrar, que
/// solo protegen el aislamiento de Android y el bloqueo de pantalla del
/// teléfono. Esta clase no sabe de la nube: con cuentas reales se escribe otra
/// implementación de [AutenticacionRepositorio] y se cambia en
/// `autenticacionRepositorioProvider`.
///
/// Si la sesión está abierta o no vive **solo en memoria**: al abrir la app (o
/// si el sistema la cierra) siempre arranca bloqueada.
class RepositorioAutenticacionLocal implements AutenticacionRepositorio {
  RepositorioAutenticacionLocal(
    this._preferencias,
    this._derivador,
    this._ahora, {
    Random? azar,
    this.iteraciones = iteracionesPorOmision,
    int? iteracionesCodigo,
  }) : iteracionesCodigo = iteracionesCodigo ?? iteraciones,
       _azar = azar ?? Random.secure();

  /// Iteraciones del hash de las contraseñas nuevas. Cada credencial guarda las
  /// suyas, así que se pueden subir sin invalidar las cuentas existentes.
  static const int iteracionesPorOmision = 150000;

  /// El código de recuperación ya es un secreto al azar de 80 bits: nadie lo
  /// adivina por fuerza bruta aunque el hash sea rápido, así que no necesita
  /// tantas iteraciones como una contraseña que alguien eligió. Con menos, crear
  /// la cuenta y recuperarla tardan lo mismo que entrar.
  static const int iteracionesCodigoPorOmision = 10000;

  final PreferenciaRepositorio _preferencias;
  final DerivadorDeClave _derivador;
  final Reloj _ahora;
  final Random _azar;
  final int iteraciones;
  final int iteracionesCodigo;

  final StreamController<EstadoAcceso> _cambios =
      StreamController<EstadoAcceso>.broadcast();

  Future<void>? _carga;
  String? _usuario;
  Credencial? _contrasena;
  Credencial? _recuperacion;
  int _fallos = 0;
  DateTime? _esperaHasta;
  bool _abierta = false;

  /// Lee la cuenta de las preferencias una sola vez. La cuenta existe solo si
  /// están el usuario y las dos credenciales: una escritura a medias no deja
  /// una cuenta a medias.
  Future<void> _asegurarCargado() => _carga ??= _cargar();

  Future<void> _cargar() async {
    final String? usuario = await _preferencias.obtener(
      clavePreferenciaUsuario,
    );
    final Credencial? contrasena = Credencial.decodificar(
      await _preferencias.obtener(clavePreferenciaContrasena),
    );
    final Credencial? recuperacion = Credencial.decodificar(
      await _preferencias.obtener(clavePreferenciaRecuperacion),
    );
    if (usuario != null && contrasena != null && recuperacion != null) {
      _usuario = usuario;
      _contrasena = contrasena;
      _recuperacion = recuperacion;
    }
    _fallos =
        int.tryParse(
          await _preferencias.obtener(clavePreferenciaFallos) ?? '',
        ) ??
        0;
    final int? espera = int.tryParse(
      await _preferencias.obtener(clavePreferenciaEspera) ?? '',
    );
    _esperaHasta = espera == null ? null : deMilisegundos(espera);
  }

  EstadoAcceso _estado() {
    final String? usuario = _usuario;
    if (usuario == null) return const SinCuenta();
    if (_abierta) return Abierta(usuario: usuario);
    return Bloqueada(
      usuario: usuario,
      intentosFallidos: _fallos,
      esperaHasta: _esperaHasta,
    );
  }

  void _emitir() => _cambios.add(_estado());

  @override
  Stream<EstadoAcceso> observarAcceso() => Stream<EstadoAcceso>.multi((
    StreamController<EstadoAcceso> c,
  ) async {
    await _asegurarCargado();
    // Sin ningún await entre el estado actual y la suscripción: no se
    // pierde un cambio que ocurra justo en medio.
    c.add(_estado());
    final StreamSubscription<EstadoAcceso> sub = _cambios.stream.listen(c.add);
    c.onCancel = sub.cancel;
  });

  // --- Hash y código ----------------------------------------------------------

  Future<Credencial> _nuevaCredencial(String secreto, int iteraciones) async {
    final List<int> sal = <int>[
      for (int i = 0; i < 16; i++) _azar.nextInt(256),
    ];
    final List<int> hash = await _derivador.derivar(
      contrasena: secreto,
      sal: sal,
      iteraciones: iteraciones,
    );
    return Credencial(iteraciones: iteraciones, sal: sal, hash: hash);
  }

  String _generarCodigo() => <String>[
    for (int i = 0; i < CodigoRecuperacion.largo; i++)
      CodigoRecuperacion.alfabeto[_azar.nextInt(
        CodigoRecuperacion.alfabeto.length,
      )],
  ].join();

  /// Comprueba [secreto] contra [credencial] aplicando la política de intentos:
  /// durante una espera ni siquiera se calcula el hash; cada fallo se guarda
  /// (para que reiniciar la app no devuelva los intentos) y, tras varios
  /// seguidos, impone una espera. Un acierto reinicia la cuenta.
  Future<void> _exigir(
    Credencial credencial,
    String secreto, {
    required String que,
  }) async {
    final DateTime? espera = _esperaHasta;
    if (espera != null && espera.isAfter(_ahora())) {
      throw FallaAcceso(
        'Hay que esperar antes de volver a intentar',
        esperaHasta: espera,
      );
    }
    final List<int> hash = await _derivador.derivar(
      contrasena: secreto,
      sal: credencial.sal,
      iteraciones: credencial.iteraciones,
    );
    if (credencial.coincideCon(hash)) {
      await _reiniciarIntentos();
      return;
    }
    final int fallos = _fallos + 1;
    final Duration? pausa = PoliticaIntentos.espera(fallos);
    final DateTime? nuevaEspera = pausa == null ? null : _ahora().add(pausa);
    await _guardarIntentos(fallos, nuevaEspera);
    _emitir();
    throw FallaAcceso(
      '$que incorrecto',
      intentosRestantes: PoliticaIntentos.restantes(fallos),
      esperaHasta: nuevaEspera,
    );
  }

  Future<void> _guardarIntentos(int fallos, DateTime? espera) async {
    try {
      await _preferencias.guardar(clavePreferenciaFallos, '$fallos');
      if (espera == null) {
        await _preferencias.eliminar(clavePreferenciaEspera);
      } else {
        await _preferencias.guardar(
          clavePreferenciaEspera,
          '${aMilisegundos(espera)}',
        );
      }
    } on Object catch (e) {
      throw FallaDatos('No se pudo guardar el intento: $e');
    }
    _fallos = fallos;
    _esperaHasta = espera;
  }

  Future<void> _reiniciarIntentos() async {
    if (_fallos == 0 && _esperaHasta == null) return;
    try {
      await _preferencias.eliminar(clavePreferenciaFallos);
      await _preferencias.eliminar(clavePreferenciaEspera);
    } on Object catch (e) {
      throw FallaDatos('No se pudo reiniciar los intentos: $e');
    }
    _fallos = 0;
    _esperaHasta = null;
  }

  Future<void> _guardar(String clave, String valor) async {
    try {
      await _preferencias.guardar(clave, valor);
    } on Object catch (e) {
      throw FallaDatos('No se pudo guardar la cuenta: $e');
    }
  }

  // --- AutenticacionRepositorio ------------------------------------------------

  @override
  Future<String> crearCuenta({
    required String usuario,
    required String contrasena,
  }) async {
    await _asegurarCargado();
    if (_usuario != null) {
      throw const FallaRegla('Ya hay una cuenta en este teléfono');
    }
    final ErrorNombreUsuario? errorUsuario = NombreUsuario.validar(usuario);
    if (errorUsuario != null) {
      throw FallaValidacion(
        'usuario',
        'El nombre de usuario no sirve: ${errorUsuario.name}',
      );
    }
    final ErrorContrasena? errorContrasena = ReglasContrasena.validar(
      contrasena,
    );
    if (errorContrasena != null) {
      throw FallaValidacion(
        'contrasena',
        'La contraseña no sirve: ${errorContrasena.name}',
      );
    }
    final String limpio = usuario.trim();
    final Credencial credencialContrasena = await _nuevaCredencial(
      contrasena,
      iteraciones,
    );
    final String codigo = _generarCodigo();
    final Credencial credencialCodigo = await _nuevaCredencial(
      codigo,
      iteracionesCodigo,
    );

    // El usuario va al final: la cuenta existe cuando están los tres datos.
    await _guardar(
      clavePreferenciaContrasena,
      credencialContrasena.codificar(),
    );
    await _guardar(clavePreferenciaRecuperacion, credencialCodigo.codificar());
    await _guardar(clavePreferenciaUsuario, limpio);

    _usuario = limpio;
    _contrasena = credencialContrasena;
    _recuperacion = credencialCodigo;
    _abierta = true;
    _emitir();
    return CodigoRecuperacion.formatear(codigo);
  }

  @override
  Future<void> iniciarSesion(String contrasena) async {
    await _asegurarCargado();
    final Credencial? credencial = _contrasena;
    if (credencial == null) throw const FallaRegla('No hay cuenta');
    if (_abierta) return;
    await _exigir(credencial, contrasena, que: 'Contraseña');
    _abierta = true;
    _emitir();
  }

  @override
  Future<void> cerrarSesion() async {
    await _asegurarCargado();
    if (_usuario == null || !_abierta) return;
    _abierta = false;
    _emitir();
  }

  @override
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  }) async {
    await _asegurarCargado();
    final Credencial? credencial = _contrasena;
    if (credencial == null) throw const FallaRegla('No hay cuenta');
    final ErrorContrasena? error = ReglasContrasena.validar(nueva);
    if (error != null) {
      throw FallaValidacion(
        'contrasena',
        'La contraseña no sirve: ${error.name}',
      );
    }
    await _exigir(credencial, actual, que: 'Contraseña');
    final Credencial nuevaCredencial = await _nuevaCredencial(
      nueva,
      iteraciones,
    );
    await _guardar(clavePreferenciaContrasena, nuevaCredencial.codificar());
    _contrasena = nuevaCredencial;
  }

  @override
  Future<String> restablecerContrasena({
    required String codigo,
    required String nueva,
  }) async {
    await _asegurarCargado();
    final Credencial? recuperacion = _recuperacion;
    if (recuperacion == null) throw const FallaRegla('No hay cuenta');
    if (!CodigoRecuperacion.tieneForma(codigo)) {
      throw const FallaValidacion(
        'codigo',
        'El código no tiene los 16 caracteres',
      );
    }
    final ErrorContrasena? error = ReglasContrasena.validar(nueva);
    if (error != null) {
      throw FallaValidacion(
        'contrasena',
        'La contraseña no sirve: ${error.name}',
      );
    }
    await _exigir(
      recuperacion,
      CodigoRecuperacion.normalizar(codigo),
      que: 'Código',
    );
    final Credencial nuevaContrasena = await _nuevaCredencial(
      nueva,
      iteraciones,
    );
    final String codigoNuevo = _generarCodigo();
    final Credencial nuevaRecuperacion = await _nuevaCredencial(
      codigoNuevo,
      iteracionesCodigo,
    );
    await _guardar(clavePreferenciaContrasena, nuevaContrasena.codificar());
    await _guardar(clavePreferenciaRecuperacion, nuevaRecuperacion.codificar());
    _contrasena = nuevaContrasena;
    _recuperacion = nuevaRecuperacion;
    _abierta = true;
    _emitir();
    return CodigoRecuperacion.formatear(codigoNuevo);
  }

  @override
  Future<String> nuevoCodigoDeRecuperacion(String contrasena) async {
    await _asegurarCargado();
    final Credencial? credencial = _contrasena;
    if (credencial == null) throw const FallaRegla('No hay cuenta');
    await _exigir(credencial, contrasena, que: 'Contraseña');
    final String codigo = _generarCodigo();
    final Credencial nueva = await _nuevaCredencial(codigo, iteracionesCodigo);
    await _guardar(clavePreferenciaRecuperacion, nueva.codificar());
    _recuperacion = nueva;
    return CodigoRecuperacion.formatear(codigo);
  }
}
