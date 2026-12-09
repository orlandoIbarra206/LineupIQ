import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/data/datos_del_telefono.dart';
import '../../../core/data/sincronizador.dart';
import '../../../core/domain/acceso.dart';
import '../../../core/domain/enums.dart';
import '../../../core/domain/nombre_usuario.dart';
import '../../../core/domain/nube.dart';
import '../../../core/domain/repositorios.dart';
import '../../../core/errors/falla.dart';

/// Estado de las acciones de la cuenta en la nube.
final class CuentaNubeEstado {
  const CuentaNubeEstado({
    this.enProceso = false,
    this.falla,
    this.correoEnviado = false,
  });

  final bool enProceso;
  final Falla? falla;

  /// Se mandó el correo para cambiar la contraseña.
  final bool correoEnviado;
}

/// En la pantalla de primer uso: `true` para entrar con una cuenta que ya
/// existe, `false` para crear una. Tras salir de la cuenta arranca en "entrar".
class ModoEntrar extends Notifier<bool> {
  @override
  bool build() => false;

  void elegir(bool entrar) => state = entrar;
}

final modoEntrarProvider = NotifierProvider<ModoEntrar, bool>(ModoEntrar.new);

/// Registrarse, entrar, conectar y salir de la cuenta en la nube.
///
/// La contraseña de la nube es la misma que abre la app y cifra la base del
/// teléfono: la persona recuerda una sola.
class CuentaNubeViewModel extends Notifier<CuentaNubeEstado> {
  static const Duration _plazoDeSubida = Duration(seconds: 15);

  @override
  CuentaNubeEstado build() => const CuentaNubeEstado();

  void limpiar() => state = const CuentaNubeEstado();

  /// Ejecuta [accion] mostrando "en proceso" y, si falla, el motivo. Devuelve si
  /// salió bien. Quien llama debe leer de `ref` lo que necesite **antes**: la
  /// acción cambia de pantalla y este notificador puede descartarse.
  Future<bool> _correr(Future<void> Function() accion) async {
    if (state.enProceso) return false;
    state = const CuentaNubeEstado(enProceso: true);
    try {
      await accion();
      if (ref.mounted) state = const CuentaNubeEstado();
      return true;
    } on Falla catch (falla) {
      if (ref.mounted) state = CuentaNubeEstado(falla: falla);
      return false;
    }
  }

  /// Crea la cuenta en la nube y la de este teléfono, y el equipo si no hay.
  Future<bool> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
    required String equipo,
  }) {
    final CuentaNube nube = ref.read(cuentaNubeProvider);
    final AutenticacionRepositorio cuenta = ref.read(
      autenticacionRepositorioProvider,
    );
    final PreferenciaRepositorio acceso = ref.read(preferenciaAccesoProvider);
    final EquipoRepositorio equipos = ref.read(equipoRepositorioProvider);
    final bool faltaEquipo = ref.read(equipoActivoProvider).value == null;
    return _correr(() async {
      await nube.registrar(
        correo: correo,
        contrasena: contrasena,
        nombre: nombre.trim(),
      );
      // El equipo antes que la cuenta local: así al abrirse la sesión ya está.
      if (faltaEquipo) {
        await equipos.crear(nombre: equipo, tipoJuego: TipoJuego.slowpitch);
      }
      await cuenta.crearCuenta(usuario: nombre, contrasena: contrasena);
      await acceso.guardar(clavePreferenciaCorreo, correo.trim());
    });
  }

  /// Entra con una cuenta que ya existe en un teléfono nuevo: baja sus datos y
  /// luego crea la cuenta de este teléfono (que los cifra).
  Future<bool> entrar({required String correo, required String contrasena}) {
    final CuentaNube nube = ref.read(cuentaNubeProvider);
    final Sincronizador sincronizador = ref.read(sincronizadorProvider);
    final AutenticacionRepositorio cuenta = ref.read(
      autenticacionRepositorioProvider,
    );
    final PreferenciaRepositorio acceso = ref.read(preferenciaAccesoProvider);
    return _correr(() async {
      final String? nombre = await nube.entrar(
        correo: correo,
        contrasena: contrasena,
      );
      try {
        await sincronizador.descargar();
      } on Falla {
        await nube.salir();
        rethrow;
      }
      await cuenta.crearCuenta(
        usuario: _nombreDeCuenta(nombre, correo),
        contrasena: contrasena,
      );
      await acceso.guardar(clavePreferenciaCorreo, correo.trim());
    });
  }

  /// Conecta con la nube una cuenta que solo estaba en este teléfono: crea la
  /// cuenta en la nube con la misma contraseña y sube todo.
  Future<bool> conectar({required String correo, required String contrasena}) {
    final CuentaNube nube = ref.read(cuentaNubeProvider);
    final Sincronizador sincronizador = ref.read(sincronizadorProvider);
    final AutenticacionRepositorio cuenta = ref.read(
      autenticacionRepositorioProvider,
    );
    final PreferenciaRepositorio acceso = ref.read(preferenciaAccesoProvider);
    final EstadoAcceso? estado = ref.read(accesoProvider).value;
    final String nombre = estado is Abierta ? estado.usuario : '';
    return _correr(() async {
      await cuenta.comprobarContrasena(contrasena);
      await nube.registrar(
        correo: correo,
        contrasena: contrasena,
        nombre: _nombreDeCuenta(nombre, correo),
      );
      await sincronizador.olvidarMarcas();
      await acceso.guardar(clavePreferenciaCorreo, correo.trim());
      await sincronizador.subir();
    });
  }

  /// Sale de la cuenta: primero sube lo pendiente (si no hay señal, no borra
  /// nada) y luego deja el teléfono como recién instalado.
  Future<bool> salirDeLaCuenta() {
    final CuentaNube nube = ref.read(cuentaNubeProvider);
    final AlmacenNube almacen = ref.read(almacenNubeProvider);
    final Sincronizador sincronizador = ref.read(sincronizadorProvider);
    final DatosDelTelefono datos = ref.read(datosDelTelefonoProvider);
    final void Function() reiniciar = ref.read(reiniciarCuentaYBaseProvider);
    final ModoEntrar modo = ref.read(modoEntrarProvider.notifier);
    return _correr(() async {
      await sincronizador.subir();
      if (!await almacen.confirmarSubida(_plazoDeSubida)) {
        throw const FallaNube(
          MotivoNube.sinInternet,
          'Quedan cambios sin subir',
        );
      }
      await nube.salir();
      modo.elegir(true);
      await datos.borrarTodo();
      reiniciar();
    });
  }

  /// "Olvidé mi contraseña": manda el correo para elegir otra.
  Future<void> enviarCorreo(String correo) async {
    if (state.enProceso) return;
    final CuentaNube nube = ref.read(cuentaNubeProvider);
    state = const CuentaNubeEstado(enProceso: true);
    try {
      await nube.restablecerPorCorreo(correo);
      if (ref.mounted) state = const CuentaNubeEstado(correoEnviado: true);
    } on Falla catch (falla) {
      if (ref.mounted) state = CuentaNubeEstado(falla: falla);
    }
  }

  /// Tras cambiar la contraseña por correo: la base de este teléfono sigue
  /// cifrada con la anterior, así que se borra y se vuelve a bajar al entrar.
  /// Lo anotado sin señal que no se haya subido se pierde (la pantalla avisa).
  Future<bool> empezarDeNuevo() {
    final CuentaNube nube = ref.read(cuentaNubeProvider);
    final DatosDelTelefono datos = ref.read(datosDelTelefonoProvider);
    final void Function() reiniciar = ref.read(reiniciarCuentaYBaseProvider);
    final ModoEntrar modo = ref.read(modoEntrarProvider.notifier);
    return _correr(() async {
      await nube.salir();
      modo.elegir(true);
      await datos.borrarTodo();
      reiniciar();
    });
  }

  static String _nombreDeCuenta(String? nombre, String correo) {
    final String limpio = (nombre ?? '').trim();
    final String base = limpio.isNotEmpty ? limpio : correo.split('@').first;
    return base.length > NombreUsuario.largoMaximo
        ? base.substring(0, NombreUsuario.largoMaximo)
        : base;
  }
}

final cuentaNubeAccionesProvider =
    NotifierProvider.autoDispose<CuentaNubeViewModel, CuentaNubeEstado>(
      CuentaNubeViewModel.new,
    );
