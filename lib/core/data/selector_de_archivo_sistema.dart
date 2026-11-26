import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

import '../domain/servicios.dart';
import '../errors/falla.dart';

/// El selector de archivos del sistema (Android: el explorador de documentos;
/// iOS: la app Archivos). No pide permisos: el sistema entrega solo el archivo
/// que la persona eligió.
class SelectorDeArchivoSistema implements SelectorDeArchivo {
  const SelectorDeArchivoSistema();

  /// Un respaldo de una temporada pesa unos cientos de KB: un archivo mucho más
  /// grande no es un respaldo y no vale la pena cargarlo en memoria.
  static const int limiteBytes = 100 * 1024 * 1024;

  @override
  Future<Uint8List?> elegir() async {
    try {
      // Sin filtro de tipo: Android no conoce la extensión `.lineupiq` y
      // ocultaría el archivo. El contenido se comprueba al leerlo.
      final XFile? archivo = await openFile();
      if (archivo == null) return null;
      if (await archivo.length() > limiteBytes) {
        throw const FallaRespaldo(
          MotivoRespaldo.noEsRespaldo,
          'El archivo es demasiado grande para ser un respaldo',
        );
      }
      return await archivo.readAsBytes();
    } on Object catch (e) {
      if (e is Falla) rethrow;
      throw FallaDatos('No se pudo abrir el archivo: $e');
    }
  }
}
