import 'dart:io';
import 'dart:typed_data';

import 'package:lineupiq/features/exportar/domain/pdf_box_score.dart';

/// Las fuentes del PDF leídas de los archivos del proyecto (en una prueba no
/// hay `rootBundle` de la aplicación).
FuentesPdf fuentesPdfDePrueba() => FuentesPdf(
  regular: _leer('assets/fonts/pdf/Roboto-Regular.ttf'),
  negrita: _leer('assets/fonts/pdf/Roboto-Bold.ttf'),
);

ByteData _leer(String ruta) {
  final Uint8List bytes = File(ruta).readAsBytesSync();
  return ByteData.view(bytes.buffer);
}
