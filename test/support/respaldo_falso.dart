import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:lineupiq/app/proveedores.dart';
import 'package:lineupiq/core/domain/respaldo.dart';
import 'package:lineupiq/core/domain/servicios.dart';
import 'package:lineupiq/core/errors/falla.dart';

/// El selector de archivos del sistema, falso: devuelve lo que se le pida.
class SelectorDeArchivoFalso implements SelectorDeArchivo {
  /// Lo que "elige" la persona; `null` simula que cancela.
  Uint8List? elegido;

  /// Hace que el siguiente intento falle (como si no se pudiera leer).
  Falla? falla;

  int veces = 0;

  @override
  Future<Uint8List?> elegir() async {
    veces++;
    final Falla? f = falla;
    if (f != null) throw f;
    return elegido;
  }
}

/// El servicio de respaldo, falso: anota lo que se le pide y responde lo que se
/// configure. El de verdad se prueba con archivos y cifrado reales aparte.
class ServicioRespaldoFalso implements ServicioRespaldo {
  ArchivoRespaldo respaldo = ArchivoRespaldo(
    bytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
    nombre: 'lineupiq-respaldo-2026-11-26.lineupiq',
  );

  /// Hace que `crear` falle.
  Falla? fallaAlCrear;

  ResumenRespaldo resumen = ResumenRespaldo(
    usuario: 'Ana Pérez',
    creadoEn: DateTime.utc(2026, 11, 26, 18, 30),
    bytes: 4,
  );

  /// Hace que `leer` falle (el archivo no es un respaldo).
  Falla? fallaAlLeer;

  /// Hace que `restaurar` falle (por ejemplo, la contraseña no abre el respaldo).
  Falla? fallaAlRestaurar;

  SecretoDeRespaldo usado = SecretoDeRespaldo.contrasena;

  int creados = 0;
  final List<String> secretosProbados = <String>[];
  int restauraciones = 0;

  @override
  Future<ArchivoRespaldo> crear() async {
    final Falla? f = fallaAlCrear;
    if (f != null) throw f;
    creados++;
    return respaldo;
  }

  @override
  ResumenRespaldo leer(Uint8List bytes) {
    final Falla? f = fallaAlLeer;
    if (f != null) throw f;
    return resumen;
  }

  @override
  Future<SecretoDeRespaldo> restaurar(Uint8List bytes, String secreto) async {
    secretosProbados.add(secreto);
    final Falla? f = fallaAlRestaurar;
    if (f != null) throw f;
    restauraciones++;
    return usado;
  }
}

/// Lo necesario para probar el respaldo y la restauración sin el sistema.
final class RespaldoFalso {
  final ServicioRespaldoFalso servicio = ServicioRespaldoFalso();
  final SelectorDeArchivoFalso selector = SelectorDeArchivoFalso()
    ..elegido = Uint8List.fromList(<int>[1, 2, 3, 4]);

  List<Override> get overrides => <Override>[
    servicioRespaldoProvider.overrideWithValue(servicio),
    selectorDeArchivoProvider.overrideWithValue(selector),
  ];
}
