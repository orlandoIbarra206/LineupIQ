import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../errors/falla.dart';
import 'credencial.dart';
import 'llave_de_datos.dart';

/// Lo que el respaldo dice de sí mismo, sin abrirlo. Todo esto ya está en claro
/// en el teléfono (el archivo de la cuenta): no se revela nada nuevo. Los datos
/// del equipo no van aquí, solo dentro de la base cifrada.
final class EncabezadoRespaldo {
  const EncabezadoRespaldo({
    required this.creadoEn,
    required this.usuario,
    required this.contrasena,
    required this.recuperacion,
    required this.esquema,
    required this.sha256,
  });

  final DateTime creadoEn;
  final String usuario;

  /// La credencial de la contraseña tal como se guarda en la cuenta (verificador
  /// y llave de la base envuelta). Abre el respaldo con la contraseña que tenía
  /// la cuenta al hacerlo.
  final String contrasena;

  /// Lo mismo con el código de recuperación.
  final String recuperacion;

  /// Versión del esquema de la base de datos respaldada.
  final int esquema;

  /// Huella de la base respaldada: delata un archivo cortado o alterado.
  final String sha256;

  Map<String, Object?> aJson() => <String, Object?>{
    'creado': creadoEn.toUtc().toIso8601String(),
    'usuario': usuario,
    'contrasena': contrasena,
    'recuperacion': recuperacion,
    'esquema': esquema,
    'sha256': sha256,
  };

  /// `null` si falta algún dato o es de otro tipo.
  static EncabezadoRespaldo? deJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final Object? creado = json['creado'];
    final Object? usuario = json['usuario'];
    final Object? contrasena = json['contrasena'];
    final Object? recuperacion = json['recuperacion'];
    final Object? esquema = json['esquema'];
    final Object? huella = json['sha256'];
    if (creado is! String ||
        usuario is! String ||
        contrasena is! String ||
        recuperacion is! String ||
        esquema is! int ||
        huella is! String) {
      return null;
    }
    final DateTime? fecha = DateTime.tryParse(creado);
    if (fecha == null) return null;
    return EncabezadoRespaldo(
      creadoEn: fecha,
      usuario: usuario,
      contrasena: contrasena,
      recuperacion: recuperacion,
      esquema: esquema,
      sha256: huella,
    );
  }
}

/// Un respaldo ya leído y comprobado: su encabezado y los bytes de la base.
final class ContenidoRespaldo {
  const ContenidoRespaldo({required this.encabezado, required this.base});

  final EncabezadoRespaldo encabezado;

  /// El archivo de la base de datos, **cifrado**.
  final Uint8List base;
}

/// El archivo de respaldo (`.lineupiq`): una firma, una versión del formato, el
/// encabezado en JSON y, a continuación, la base de datos cifrada tal cual.
///
/// ```
/// "LINEUPIQ"   8 bytes (firma)
/// versión      1 byte
/// largo        4 bytes (entero, big-endian) del encabezado
/// encabezado   JSON en UTF-8
/// base         el resto del archivo
/// ```
abstract final class FormatoRespaldo {
  static const int version = 1;
  static const String extension = 'lineupiq';

  static final List<int> _firma = ascii.encode('LINEUPIQ');
  static const int _largoMaximoEncabezado = 64 * 1024;

  static Uint8List codificar(EncabezadoRespaldo encabezado, Uint8List base) {
    final List<int> json = utf8.encode(jsonEncode(encabezado.aJson()));
    final BytesBuilder salida = BytesBuilder(copy: false)
      ..add(_firma)
      ..addByte(version)
      ..add(<int>[
        (json.length >> 24) & 0xFF,
        (json.length >> 16) & 0xFF,
        (json.length >> 8) & 0xFF,
        json.length & 0xFF,
      ])
      ..add(json)
      ..add(base);
    return salida.takeBytes();
  }

  /// La huella que va en el encabezado para [base].
  static String huella(List<int> base) => sha256.convert(base).toString();

  /// Lee y comprueba [bytes]. Lanza `FallaRespaldo` si no es un respaldo
  /// (`noEsRespaldo`), si es de una versión de formato más nueva
  /// (`deVersionNueva`) o si está incompleto o alterado (`danado`).
  static ContenidoRespaldo decodificar(Uint8List bytes) {
    const int cabecera = 8 + 1 + 4;
    if (bytes.length < cabecera || !_empiezaConFirma(bytes)) {
      throw const FallaRespaldo(
        MotivoRespaldo.noEsRespaldo,
        'El archivo no es un respaldo de LineupIQ',
      );
    }
    if (bytes[8] > version) {
      throw FallaRespaldo(
        MotivoRespaldo.deVersionNueva,
        'Respaldo con formato ${bytes[8]}; esta app entiende hasta $version',
      );
    }
    final int largo =
        (bytes[9] << 24) | (bytes[10] << 16) | (bytes[11] << 8) | bytes[12];
    if (largo <= 0 ||
        largo > _largoMaximoEncabezado ||
        cabecera + largo > bytes.length) {
      throw const FallaRespaldo(
        MotivoRespaldo.danado,
        'El encabezado del respaldo está incompleto',
      );
    }
    final EncabezadoRespaldo? encabezado;
    try {
      encabezado = EncabezadoRespaldo.deJson(
        jsonDecode(utf8.decode(bytes.sublist(cabecera, cabecera + largo))),
      );
    } on FormatException {
      throw const FallaRespaldo(
        MotivoRespaldo.danado,
        'El encabezado del respaldo no se puede leer',
      );
    }
    final Credencial? contrasena = Credencial.decodificar(
      encabezado?.contrasena,
    );
    final Credencial? recuperacion = Credencial.decodificar(
      encabezado?.recuperacion,
    );
    if (encabezado == null ||
        contrasena == null ||
        recuperacion == null ||
        contrasena.llave.length != LlaveDeDatos.largo ||
        recuperacion.llave.length != LlaveDeDatos.largo) {
      throw const FallaRespaldo(
        MotivoRespaldo.danado,
        'Al respaldo le faltan datos de la cuenta',
      );
    }
    final Uint8List base = Uint8List.sublistView(bytes, cabecera + largo);
    if (base.isEmpty || huella(base) != encabezado.sha256) {
      throw const FallaRespaldo(
        MotivoRespaldo.danado,
        'El respaldo está incompleto o fue alterado',
      );
    }
    return ContenidoRespaldo(encabezado: encabezado, base: base);
  }

  static bool _empiezaConFirma(Uint8List bytes) {
    for (int i = 0; i < _firma.length; i++) {
      if (bytes[i] != _firma[i]) return false;
    }
    return true;
  }
}
