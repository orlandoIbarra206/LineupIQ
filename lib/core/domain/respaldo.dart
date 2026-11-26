import 'dart:typed_data';

/// Un respaldo listo para guardar o compartir: un solo archivo con todos los
/// datos del equipo, **cifrado**.
final class ArchivoRespaldo {
  const ArchivoRespaldo({required this.bytes, required this.nombre});

  final Uint8List bytes;

  /// Nombre sugerido, con su extensión (`lineupiq-respaldo-2026-11-26.lineupiq`).
  final String nombre;
}

/// Lo que se puede ver de un respaldo sin abrirlo: de quién es y cuándo se hizo.
/// Los datos del equipo no se ven: están cifrados.
final class ResumenRespaldo {
  const ResumenRespaldo({
    required this.usuario,
    required this.creadoEn,
    required this.bytes,
  });

  final String usuario;
  final DateTime creadoEn;

  /// Tamaño del archivo.
  final int bytes;
}

/// Con qué se abrió el respaldo al restaurarlo.
enum SecretoDeRespaldo { contrasena, codigoDeRecuperacion }

/// Respaldo y restauración de **todos** los datos del teléfono (cuenta, equipo,
/// jugadores, juegos y turnos).
///
/// El respaldo es la base de datos ya cifrada más lo necesario para abrirla: se
/// lee con la contraseña (o el código de recuperación) que tenía la cuenta
/// **cuando se hizo**. Sin ellos el archivo no revela nada, así que se puede
/// guardar en la nube o mandar por mensaje sin exponer las estadísticas.
///
/// Los métodos lanzan una `Falla`: `FallaRespaldo` si el archivo no sirve o la
/// contraseña no lo abre, `FallaRegla` si no hay cuenta que respaldar y
/// `FallaDatos` si falló el almacenamiento.
abstract interface class ServicioRespaldo {
  /// Genera el respaldo de lo que hay ahora en este teléfono. La sesión debe
  /// estar abierta (la base de datos, abierta).
  Future<ArchivoRespaldo> crear();

  /// Lee la información visible de [bytes]. No necesita contraseña. Lanza
  /// `FallaRespaldo` si no es un respaldo, está dañado o es de una versión más
  /// nueva de la app.
  ResumenRespaldo leer(Uint8List bytes);

  /// Reemplaza los datos de este teléfono por los de [bytes], abriéndolos con
  /// [secreto] (la contraseña del respaldo o su código de recuperación). Solo se
  /// permite en un teléfono **sin cuenta**: restaurar sobre una cuenta existente
  /// la borraría. Lanza `FallaRespaldo` con `yaHayCuenta` en ese caso.
  ///
  /// Después hay que volver a leer la cuenta y la base (ver
  /// `reiniciarCuentaYBaseProvider`).
  Future<SecretoDeRespaldo> restaurar(Uint8List bytes, String secreto);
}
