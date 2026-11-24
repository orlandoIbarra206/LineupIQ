import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:share_plus/share_plus.dart';

import '../domain/servicios.dart';
import '../errors/falla.dart';

/// Comparte con el menú del sistema usando `share_plus`.
///
/// El archivo se pasa como bytes (`XFile.fromData`): el paquete lo escribe en la
/// carpeta temporal y lo entrega a la otra app; no queda nada guardado en la
/// carpeta de la aplicación.
class ServicioCompartirSharePlus implements ServicioCompartir {
  const ServicioCompartirSharePlus();

  @override
  Future<ResultadoCompartir> compartirArchivo({
    required Uint8List bytes,
    required String nombreArchivo,
    required String tipoMime,
    required String texto,
    String? asunto,
    Rect? origen,
  }) async {
    try {
      final ShareResult resultado = await SharePlus.instance.share(
        ShareParams(
          text: texto,
          subject: asunto,
          title: asunto,
          sharePositionOrigin: origen,
          files: <XFile>[XFile.fromData(bytes, mimeType: tipoMime)],
          fileNameOverrides: <String>[nombreArchivo],
        ),
      );
      return switch (resultado.status) {
        ShareResultStatus.success => ResultadoCompartir.compartido,
        ShareResultStatus.dismissed => ResultadoCompartir.cancelado,
        ShareResultStatus.unavailable => ResultadoCompartir.desconocido,
      };
    } on Object catch (e) {
      // Cualquier fallo del sistema (no hay app que reciba el archivo, el
      // archivo no se pudo escribir…) se vuelve una falla del dominio.
      throw FallaDatos('No se pudo abrir el menú de compartir: $e');
    }
  }
}
