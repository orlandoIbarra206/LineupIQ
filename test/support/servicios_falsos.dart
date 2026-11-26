import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:lineupiq/app/proveedores.dart';
import 'package:lineupiq/core/domain/servicios.dart';
import 'package:lineupiq/features/exportar/presentation/exportar_providers.dart';

import 'fuentes_pdf.dart';

/// Un archivo que la app pidió compartir.
final class Compartido {
  const Compartido({
    required this.bytes,
    required this.nombreArchivo,
    required this.tipoMime,
    required this.texto,
    required this.asunto,
    required this.origen,
  });

  final Uint8List bytes;
  final String nombreArchivo;
  final String tipoMime;
  final String texto;
  final String? asunto;

  /// El rectángulo al que se ancla el menú (iPad); `null` si no se pasó.
  final Rect? origen;
}

/// El menú de compartir del sistema, falso: anota lo que se le pide compartir.
///
/// [falla] hace que el siguiente intento lance un error (como cuando el
/// sistema no puede abrir el menú); [espera] detiene el intento hasta que se
/// complete, para probar el estado "preparando".
class ServicioCompartirFalso implements ServicioCompartir {
  final List<Compartido> compartidos = <Compartido>[];
  bool falla = false;
  Completer<void>? espera;

  /// Lo que responde el sistema: por omisión la persona eligió dónde enviarlo.
  /// Con [ResultadoCompartir.cancelado] se simula que cerró el menú sin elegir.
  ResultadoCompartir resultado = ResultadoCompartir.compartido;

  @override
  Future<ResultadoCompartir> compartirArchivo({
    required Uint8List bytes,
    required String nombreArchivo,
    required String tipoMime,
    required String texto,
    String? asunto,
    Rect? origen,
  }) async {
    final Completer<void>? detenido = espera;
    if (detenido != null) await detenido.future;
    if (falla) throw StateError('El sistema no pudo abrir el menú');
    compartidos.add(
      Compartido(
        bytes: bytes,
        nombreArchivo: nombreArchivo,
        tipoMime: tipoMime,
        texto: texto,
        asunto: asunto,
        origen: origen,
      ),
    );
    return resultado;
  }
}

/// Los 8 bytes con que empieza todo PNG.
final Uint8List firmaPng = Uint8List.fromList(<int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
]);

/// Lo que "captura" la imagen en las pruebas de widgets: la captura real
/// necesita el reloj real (ver `capturarPng`) y se prueba aparte.
final Uint8List pngFalso = Uint8List.fromList(<int>[...firmaPng, 1, 2, 3, 4]);

/// Lo necesario para probar la pantalla de exportar sin el sistema.
final class ExportacionFalsa {
  ExportacionFalsa({this.capturaFalla = false});

  final ServicioCompartirFalso servicio = ServicioCompartirFalso();

  /// La captura de la imagen lanza un error.
  bool capturaFalla;

  /// Sustituye el menú del sistema, la captura de la imagen y la carga de las
  /// fuentes del PDF (de los archivos, sin el `rootBundle` de la app).
  List<Override> get overrides => <Override>[
    servicioCompartirProvider.overrideWithValue(servicio),
    capturadorImagenProvider.overrideWithValue((GlobalKey clave) async {
      if (capturaFalla) throw StateError('No se pudo capturar');
      return pngFalso;
    }),
    cargadorFuentesPdfProvider.overrideWithValue(
      () async => fuentesPdfDePrueba(),
    ),
  ];
}
