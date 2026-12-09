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
import 'llave_de_datos.dart';

/// Claves donde vive la cuenta. La contraseña y el código de recuperación se
/// guardan solo como [Credencial] (verificador lento con sal y la llave de la
/// base envuelta), nunca en claro.
const String clavePreferenciaUsuario = 'cuenta.usuario';
const String clavePreferenciaContrasena = 'cuenta.contrasena';
const String clavePreferenciaRecuperacion = 'cuenta.recuperacion';
const String clavePreferenciaFallos = 'acceso.fallos';
const String clavePreferenciaEspera = 'acceso.espera_hasta';

/// "1" cuando la entrada rápida con el PIN del teléfono está activada.
const String clavePreferenciaRapida = 'acceso.rapida';

/// La cuenta local: usuario, contraseña verificada con un hash lento, código de
/// recuperación y bloqueo progresivo tras equivocarse.
///
/// Qué protege: la contraseña decide quién **abre la app** y además **cifra la
/// base de datos**. Al crear la cuenta se genera una llave al azar que cifra el
/// archivo; esa llave se guarda envuelta con la contraseña y con el código de
/// recuperación (ver [LlaveDeDatos]) en un archivo aparte, fuera de la base. Al
/// abrir la app la base ni siquiera se abre hasta que se escribe la contraseña
/// correcta: con el archivo copiado y sin ella no hay nada que leer.
///
/// Esta clase no sabe de la nube: con cuentas reales se escribe otra
/// implementación de [AutenticacionRepositorio] y se cambia en
/// `autenticacionRepositorioProvider`.
///
/// Si la sesión está abierta o no vive **solo en memoria**: al abrir la app (o
/// si el sistema la cierra) siempre arranca bloqueada.
class RepositorioAutenticacionLocal
    implements AutenticacionRepositorio, LlaveDeBase {
  RepositorioAutenticacionLocal(
    this._preferencias,
    this._derivador,
    this._ahora, {
    Random? azar,
    this.iteraciones = iteracionesPorOmision,
    int? iteracionesCodigo,
    this._cifrarBase,
    this._almacenRapida,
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

  /// Cifra la base de datos ya abierta (en claro) con la llave recién creada.
  /// `null` donde no hay nada que cifrar (las pruebas, con base en memoria).
  final Future<void> Function(List<int> llave)? _cifrarBase;

  /// Donde se guarda la llave de la base protegida por el PIN del teléfono.
  /// `null` donde no existe (entonces la entrada rápida no se puede activar).
  final AlmacenDeLlaveRapida? _almacenRapida;

  final StreamController<EstadoAcceso> _cambios =
      StreamController<EstadoAcceso>.broadcast();

  /// La llave de la base: se completa una sola vez, cuando la contraseña (o el
  /// código) la desbloquea. La base de datos espera aquí para abrirse.
  final Completer<List<int>> _llave = Completer<List<int>>();

  Future<void>? _carga;
  String? _usuario;
  Credencial? _contrasena;
  Credencial? _recuperacion;
  int _fallos = 0;
  DateTime? _esperaHasta;
  bool _abierta = false;
  bool _rapida = false;

  /// Lee la cuenta del almacén una sola vez. La cuenta existe solo si están el
  /// usuario y las dos credenciales con su llave: una escritura a medias no
  /// deja una cuenta a medias.
  Future<void> _asegurarCargado() => _carga ??= _cargar();

  @override
  Future<List<int>?> esperarLlave() async {
    await _asegurarCargado();
    if (_usuario == null) return null;
    return _llave.future;
  }

  void _entregar(List<int> llave) {
    if (!_llave.isCompleted) _llave.complete(llave);
  }

  /// La llave de [credencial], desenvuelta con [maestra].
  List<int> _abrirLlave(Credencial credencial, List<int> maestra) {
    final List<int>? llave = LlaveDeDatos.desenvolver(
      credencial.llave,
      maestra,
    );
    if (llave == null) {
      throw const FallaDatos('La llave de la base de datos está dañada');
    }
    return llave;
  }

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
    if (usuario != null &&
        contrasena != null &&
        recuperacion != null &&
        contrasena.llave.length == LlaveDeDatos.largo &&
        recuperacion.llave.length == LlaveDeDatos.largo) {
      _usuario = usuario;
      _contrasena = contrasena;
      _recuperacion = recuperacion;
      _rapida =
          await _preferencias.obtener(clavePreferenciaRapida) == '1' &&
          _almacenRapida != null;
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
    if (_abierta) return Abierta(usuario: usuario, entradaRapida: _rapida);
    return Bloqueada(
      usuario: usuario,
      intentosFallidos: _fallos,
      esperaHasta: _esperaHasta,
      entradaRapida: _rapida,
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

  /// Una credencial nueva para [secreto]: su verificador y la [llave] de la base
  /// envuelta con él. Todas las credenciales envuelven la misma llave.
  Future<Credencial> _nuevaCredencial(
    String secreto,
    int iteraciones,
    List<int> llave,
  ) async {
    final List<int> sal = <int>[
      for (int i = 0; i < 16; i++) _azar.nextInt(256),
    ];
    final List<int> maestra = await _derivador.derivar(
      contrasena: secreto,
      sal: sal,
      iteraciones: iteraciones,
    );
    return Credencial(
      iteraciones: iteraciones,
      sal: sal,
      hash: LlaveDeDatos.verificador(maestra),
      llave: LlaveDeDatos.envolver(llave, maestra),
    );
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
  /// seguidos, impone una espera. Un acierto reinicia la cuenta y devuelve la
  /// clave maestra con la que se desenvuelve la llave de la base.
  Future<List<int>> _exigir(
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
    final List<int> maestra = await _derivador.derivar(
      contrasena: secreto,
      sal: credencial.sal,
      iteraciones: credencial.iteraciones,
    );
    if (credencial.coincideCon(LlaveDeDatos.verificador(maestra))) {
      await _reiniciarIntentos();
      return maestra;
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
    final List<int> llave = LlaveDeDatos.generar(_azar);
    final Credencial credencialContrasena = await _nuevaCredencial(
      contrasena,
      iteraciones,
      llave,
    );
    final String codigo = _generarCodigo();
    final Credencial credencialCodigo = await _nuevaCredencial(
      codigo,
      iteracionesCodigo,
      llave,
    );

    // Primero se guarda todo (el usuario al final: la cuenta existe cuando
    // están los tres datos) y después se cifra la base. Si la app se cierra a
    // media operación la llave ya está a salvo y la base se cifra al volver a
    // abrirla; al revés se perdería la base con una llave que nadie guardó.
    await _guardar(
      clavePreferenciaContrasena,
      credencialContrasena.codificar(),
    );
    await _guardar(clavePreferenciaRecuperacion, credencialCodigo.codificar());
    await _guardar(clavePreferenciaUsuario, limpio);
    try {
      await _cifrarBase?.call(llave);
    } on Object catch (e) {
      // Sin base cifrada no hay cuenta: se deshace para poder reintentar.
      await _preferencias.eliminar(clavePreferenciaUsuario);
      await _preferencias.eliminar(clavePreferenciaContrasena);
      await _preferencias.eliminar(clavePreferenciaRecuperacion);
      throw FallaDatos('No se pudo cifrar la base de datos: $e');
    }

    _usuario = limpio;
    _contrasena = credencialContrasena;
    _recuperacion = credencialCodigo;
    _abierta = true;
    _entregar(llave);
    _emitir();
    return CodigoRecuperacion.formatear(codigo);
  }

  @override
  Future<void> iniciarSesion(String contrasena) async {
    await _asegurarCargado();
    final Credencial? credencial = _contrasena;
    if (credencial == null) throw const FallaRegla('No hay cuenta');
    if (_abierta) return;
    final List<int> maestra = await _exigir(
      credencial,
      contrasena,
      que: 'Contraseña',
    );
    _entregar(_abrirLlave(credencial, maestra));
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
  Future<void> comprobarContrasena(String contrasena) async {
    await _asegurarCargado();
    final Credencial? credencial = _contrasena;
    if (credencial == null) throw const FallaRegla('No hay cuenta');
    await _exigir(credencial, contrasena, que: 'Contraseña');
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
    final List<int> maestra = await _exigir(
      credencial,
      actual,
      que: 'Contraseña',
    );
    // La llave de la base es la misma: solo se vuelve a envolver con la nueva.
    final Credencial nuevaCredencial = await _nuevaCredencial(
      nueva,
      iteraciones,
      _abrirLlave(credencial, maestra),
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
    final List<int> maestra = await _exigir(
      recuperacion,
      CodigoRecuperacion.normalizar(codigo),
      que: 'Código',
    );
    // El código desenvuelve la misma llave que la contraseña: con ella se
    // vuelve a envolver con la contraseña nueva y con un código nuevo.
    final List<int> llave = _abrirLlave(recuperacion, maestra);
    final Credencial nuevaContrasena = await _nuevaCredencial(
      nueva,
      iteraciones,
      llave,
    );
    final String codigoNuevo = _generarCodigo();
    final Credencial nuevaRecuperacion = await _nuevaCredencial(
      codigoNuevo,
      iteracionesCodigo,
      llave,
    );
    await _guardar(clavePreferenciaContrasena, nuevaContrasena.codificar());
    await _guardar(clavePreferenciaRecuperacion, nuevaRecuperacion.codificar());
    _contrasena = nuevaContrasena;
    _recuperacion = nuevaRecuperacion;
    _abierta = true;
    _entregar(llave);
    _emitir();
    return CodigoRecuperacion.formatear(codigoNuevo);
  }

  @override
  Future<String> nuevoCodigoDeRecuperacion(String contrasena) async {
    await _asegurarCargado();
    final Credencial? credencial = _contrasena;
    if (credencial == null) throw const FallaRegla('No hay cuenta');
    final List<int> maestra = await _exigir(
      credencial,
      contrasena,
      que: 'Contraseña',
    );
    final String codigo = _generarCodigo();
    final Credencial nueva = await _nuevaCredencial(
      codigo,
      iteracionesCodigo,
      _abrirLlave(credencial, maestra),
    );
    await _guardar(clavePreferenciaRecuperacion, nueva.codificar());
    _recuperacion = nueva;
    return CodigoRecuperacion.formatear(codigo);
  }

  // --- Entrada rápida con el PIN del teléfono ---------------------------------
  //
  // La llave de la base se guarda además en el Keystore/Keychain del teléfono,
  // de donde solo sale tras el PIN, patrón o huella. Es una segunda puerta a la
  // misma llave: la contraseña sigue sirviendo y no cambia nada de lo anterior.
  // Los intentos fallidos de la contraseña no cuentan aquí: el teléfono lleva
  // su propia cuenta de intentos del PIN.

  @override
  Future<bool> activarEntradaRapida(String contrasena) async {
    await _asegurarCargado();
    final Credencial? credencial = _contrasena;
    if (credencial == null) throw const FallaRegla('No hay cuenta');
    final AlmacenDeLlaveRapida? almacen = _almacenRapida;
    if (almacen == null) {
      throw const FallaNoDisponible('Este teléfono no guarda llaves seguras');
    }
    final List<int> maestra = await _exigir(
      credencial,
      contrasena,
      que: 'Contraseña',
    );
    final List<int> llave = _abrirLlave(credencial, maestra);
    if (!await almacen.guardar(llave)) return false;
    await _guardar(clavePreferenciaRapida, '1');
    _rapida = true;
    _emitir();
    return true;
  }

  @override
  Future<void> desactivarEntradaRapida() async {
    await _asegurarCargado();
    if (!_rapida) return;
    try {
      await _almacenRapida?.borrar();
    } on Object {
      // Se apaga aunque no se pueda borrar: sin la marca nunca se lee.
    }
    try {
      await _preferencias.eliminar(clavePreferenciaRapida);
    } on Object catch (e) {
      throw FallaDatos('No se pudo apagar la entrada rápida: $e');
    }
    _rapida = false;
    _emitir();
  }

  @override
  Future<bool> entrarConDispositivo() async {
    await _asegurarCargado();
    if (_usuario == null) throw const FallaRegla('No hay cuenta');
    final AlmacenDeLlaveRapida? almacen = _almacenRapida;
    if (!_rapida || almacen == null) {
      throw const FallaRegla('La entrada rápida no está activada');
    }
    if (_abierta) return true;
    final List<int>? llave;
    try {
      llave = await almacen.leer();
    } on FallaDatos {
      // La llave ya no se puede leer: se apaga para volver a la contraseña.
      await desactivarEntradaRapida();
      rethrow;
    }
    if (llave == null) return false;
    if (llave.length != LlaveDeDatos.largo) {
      await desactivarEntradaRapida();
      throw const FallaDatos('La llave guardada en el teléfono está dañada');
    }
    _entregar(llave);
    _abierta = true;
    _emitir();
    return true;
  }
}
