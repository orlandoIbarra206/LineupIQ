import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show GeneratedDatabase;
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' show SqliteException;

import '../domain/acceso.dart';
import '../domain/entidades.dart';
import '../domain/repositorios.dart';
import '../domain/respaldo.dart';
import '../domain/servicios.dart';
import '../errors/falla.dart';
import 'abrir_base_de_datos.dart';
import 'credencial.dart';
import 'formato_respaldo.dart';
import 'llave_de_datos.dart';
import 'repositorio_autenticacion_local.dart';

/// El respaldo de este teléfono: la base de datos cifrada más lo que hace falta
/// para abrirla, en un solo archivo (ver [FormatoRespaldo]).
///
/// **Crear** copia la base con `VACUUM INTO`: una copia consistente, hecha por
/// SQLite aunque la app esté escribiendo, que conserva el cifrado y la misma
/// llave. **Restaurar** comprueba el archivo y la contraseña *antes* de tocar
/// nada, y solo después reemplaza la base y la cuenta de este teléfono.
class ServicioRespaldoLocal implements ServicioRespaldo {
  ServicioRespaldoLocal({
    required this._base,
    required this._acceso,
    required this._derivador,
    required this._ahora,
    required this._carpetaDeBase,
    this._almacenRapida,
  });

  final GeneratedDatabase _base;

  /// La cuenta (el archivo que se lee antes de abrir la base).
  final PreferenciaRepositorio _acceso;
  final DerivadorDeClave _derivador;
  final Reloj _ahora;

  /// La carpeta donde vive el archivo de la base de datos.
  final Future<Directory> Function() _carpetaDeBase;
  final AlmacenDeLlaveRapida? _almacenRapida;

  Future<File> _archivoDe(String sufijo) async {
    final Directory carpeta = await _carpetaDeBase();
    await carpeta.create(recursive: true);
    return File(p.join(carpeta.path, '$nombreArchivoBase$sufijo'));
  }

  @override
  Future<ArchivoRespaldo> crear() async {
    final String? usuario = await _acceso.obtener(clavePreferenciaUsuario);
    final String? contrasena = await _acceso.obtener(
      clavePreferenciaContrasena,
    );
    final String? recuperacion = await _acceso.obtener(
      clavePreferenciaRecuperacion,
    );
    if (usuario == null || contrasena == null || recuperacion == null) {
      throw const FallaRegla('No hay cuenta que respaldar');
    }
    final File copia = await _archivoDe('.respaldo');
    try {
      if (copia.existsSync()) copia.deleteSync();
      await _base.customStatement('VACUUM INTO ?', <Object?>[copia.path]);
      final Uint8List base = await copia.readAsBytes();
      final DateTime ahora = _ahora();
      final Uint8List archivo = FormatoRespaldo.codificar(
        EncabezadoRespaldo(
          creadoEn: ahora,
          usuario: usuario,
          contrasena: contrasena,
          recuperacion: recuperacion,
          esquema: _base.schemaVersion,
          sha256: FormatoRespaldo.huella(base),
        ),
        base,
      );
      return ArchivoRespaldo(bytes: archivo, nombre: _nombre(ahora));
    } on Object catch (e) {
      if (e is Falla) rethrow;
      throw FallaDatos('No se pudo hacer el respaldo: $e');
    } finally {
      // La copia temporal ya está dentro del respaldo (y cifrada): no se queda.
      if (copia.existsSync()) copia.deleteSync();
    }
  }

  String _nombre(DateTime fecha) {
    final DateTime local = fecha.toLocal();
    String dos(int n) => n.toString().padLeft(2, '0');
    return 'lineupiq-respaldo-${local.year}-${dos(local.month)}-${dos(local.day)}'
        '.${FormatoRespaldo.extension}';
  }

  @override
  ResumenRespaldo leer(Uint8List bytes) {
    final EncabezadoRespaldo encabezado = FormatoRespaldo.decodificar(bytes)
        .encabezado;
    _exigirEsquemaConocido(encabezado.esquema);
    return ResumenRespaldo(
      usuario: encabezado.usuario,
      creadoEn: encabezado.creadoEn,
      bytes: bytes.length,
    );
  }

  void _exigirEsquemaConocido(int esquema) {
    if (esquema > _base.schemaVersion) {
      throw FallaRespaldo(
        MotivoRespaldo.deVersionNueva,
        'Respaldo del esquema $esquema; esta app llega al '
        '${_base.schemaVersion}',
      );
    }
  }

  @override
  Future<SecretoDeRespaldo> restaurar(Uint8List bytes, String secreto) async {
    // Con cuenta no se restaura: sería borrarla. La regla vive aquí y no solo
    // en la pantalla para que ningún camino la salte.
    if (await _acceso.obtener(clavePreferenciaUsuario) != null) {
      throw const FallaRespaldo(
        MotivoRespaldo.yaHayCuenta,
        'Este teléfono ya tiene una cuenta',
      );
    }
    final ContenidoRespaldo contenido = FormatoRespaldo.decodificar(bytes);
    final EncabezadoRespaldo encabezado = contenido.encabezado;
    _exigirEsquemaConocido(encabezado.esquema);

    // 1. Comprobar la contraseña: nada cambia hasta saber que abre el respaldo.
    final (List<int> llave, SecretoDeRespaldo usado) = await _abrirLlave(
      encabezado,
      secreto,
    );

    // 2. Dejar la base del respaldo junto a la actual y comprobar que esa llave
    //    la abre. Si falla, se descarta y no se toca nada.
    final File preparada = await _archivoDe('.restaurando');
    try {
      await preparada.writeAsBytes(contenido.base, flush: true);
      try {
        final int version = versionDeEsquemaCifrada(
          preparada.path,
          LlaveDeDatos.hex(llave),
        );
        _exigirEsquemaConocido(version);
      } on SqliteException {
        throw const FallaRespaldo(
          MotivoRespaldo.danado,
          'La base del respaldo no se abre con su llave',
        );
      }

      // 3. Cerrar la base actual (en claro y casi vacía, sin cuenta), guardar la
      //    cuenta del respaldo y poner su base en su lugar. La cuenta va antes:
      //    si algo se interrumpe, volver a restaurar el mismo archivo basta.
      await _base.close();
      await _guardarCuenta(encabezado);
      await _reemplazarBase(preparada);
    } on Object catch (e) {
      if (e is Falla) rethrow;
      throw FallaDatos('No se pudo restaurar el respaldo: $e');
    } finally {
      if (preparada.existsSync()) preparada.deleteSync();
    }
    return usado;
  }

  /// La llave de la base, abierta con [secreto]: primero como contraseña y, si no
  /// es y tiene la forma de un código, como código de recuperación.
  Future<(List<int>, SecretoDeRespaldo)> _abrirLlave(
    EncabezadoRespaldo encabezado,
    String secreto,
  ) async {
    final Credencial contrasena = Credencial.decodificar(
      encabezado.contrasena,
    )!;
    final List<int>? conContrasena = await _desenvolver(contrasena, secreto);
    if (conContrasena != null) {
      return (conContrasena, SecretoDeRespaldo.contrasena);
    }
    if (CodigoRecuperacion.tieneForma(secreto)) {
      final Credencial recuperacion = Credencial.decodificar(
        encabezado.recuperacion,
      )!;
      final List<int>? conCodigo = await _desenvolver(
        recuperacion,
        CodigoRecuperacion.normalizar(secreto),
      );
      if (conCodigo != null) {
        return (conCodigo, SecretoDeRespaldo.codigoDeRecuperacion);
      }
    }
    throw const FallaRespaldo(
      MotivoRespaldo.secretoIncorrecto,
      'La contraseña o el código no abre este respaldo',
    );
  }

  Future<List<int>?> _desenvolver(Credencial credencial, String secreto) async {
    final List<int> maestra = await _derivador.derivar(
      contrasena: secreto,
      sal: credencial.sal,
      iteraciones: credencial.iteraciones,
    );
    if (!credencial.coincideCon(LlaveDeDatos.verificador(maestra))) return null;
    return LlaveDeDatos.desenvolver(credencial.llave, maestra);
  }

  /// Deja la cuenta del respaldo como la de este teléfono. Los intentos
  /// fallidos y la entrada rápida del teléfono anterior no se heredan: la llave
  /// guardada en el Keystore era de otra base.
  Future<void> _guardarCuenta(EncabezadoRespaldo encabezado) async {
    try {
      await _almacenRapida?.borrar();
    } on Object {
      // Sin la marca de abajo esa llave nunca se lee.
    }
    await _acceso.eliminar(clavePreferenciaRapida);
    await _acceso.eliminar(clavePreferenciaFallos);
    await _acceso.eliminar(clavePreferenciaEspera);
    await _acceso.guardar(clavePreferenciaContrasena, encabezado.contrasena);
    await _acceso.guardar(
      clavePreferenciaRecuperacion,
      encabezado.recuperacion,
    );
    // El usuario al final: la cuenta existe cuando están los tres datos.
    await _acceso.guardar(clavePreferenciaUsuario, encabezado.usuario);
  }

  /// Sustituye el archivo de la base por [preparada] y borra los restos de la
  /// anterior (su diario). La base ya está cerrada.
  Future<void> _reemplazarBase(File preparada) async {
    for (final String sufijo in <String>['', '-journal', '-wal', '-shm']) {
      final File viejo = await _archivoDe(sufijo);
      if (viejo.existsSync()) viejo.deleteSync();
    }
    await preparada.rename((await _archivoDe('')).path);
  }
}
