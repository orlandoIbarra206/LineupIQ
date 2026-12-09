import 'dart:io';

import 'package:drift/drift.dart' show GeneratedDatabase;
import 'package:path/path.dart' as p;

import '../domain/nube.dart';
import '../domain/repositorios.dart';
import '../domain/servicios.dart';
import 'abrir_base_de_datos.dart';
import 'repositorio_autenticacion_local.dart';

/// Clave (en el archivo de la cuenta) del correo de la nube vinculado a este
/// teléfono. Se lee antes de abrir la base, como el resto de la cuenta.
const String clavePreferenciaCorreo = 'cuenta.correo';

/// Borra la base y la cuenta de este teléfono.
class DatosDelTelefonoLocal implements DatosDelTelefono {
  DatosDelTelefonoLocal({
    required this._base,
    required this._acceso,
    required this._carpetaDeBase,
    this._almacenRapida,
  });

  static const Duration _plazoDeCierre = Duration(seconds: 2);

  final GeneratedDatabase _base;
  final PreferenciaRepositorio _acceso;
  final Future<Directory> Function() _carpetaDeBase;
  final AlmacenDeLlaveRapida? _almacenRapida;

  @override
  Future<void> borrarTodo() async {
    try {
      await _almacenRapida?.borrar();
    } on Object {
      // Sin la marca de abajo esa llave nunca se lee.
    }
    // Con la app bloqueada la base está esperando la contraseña para abrirse y
    // `close` no termina nunca (Drift espera a que abra): no hay nada abierto
    // que cerrar, así que se espera solo un momento.
    await _base.close().timeout(_plazoDeCierre, onTimeout: () {});
    final Directory carpeta = await _carpetaDeBase();
    // Primero la base: si algo se interrumpe, quedaría una cuenta con una base
    // nueva y vacía, no una base cifrada sin cuenta que la abra.
    for (final String sufijo in <String>['', '-journal', '-wal', '-shm']) {
      final File archivo = File(
        p.join(carpeta.path, '$nombreArchivoBase$sufijo'),
      );
      if (archivo.existsSync()) archivo.deleteSync();
    }
    for (final String clave in <String>[
      clavePreferenciaUsuario,
      clavePreferenciaContrasena,
      clavePreferenciaRecuperacion,
      clavePreferenciaFallos,
      clavePreferenciaEspera,
      clavePreferenciaRapida,
      clavePreferenciaCorreo,
    ]) {
      await _acceso.eliminar(clave);
    }
  }
}
