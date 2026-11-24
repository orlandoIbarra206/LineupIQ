import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/pdf_box_score.dart';
import 'tarjeta_box_score.dart';

/// Cómo se convierte la tarjeta en PNG. Las pruebas lo sustituyen: la captura
/// real necesita el reloj real y no corre dentro de una prueba de widgets.
typedef CapturadorImagen = Future<Uint8List> Function(GlobalKey clave);

final capturadorImagenProvider = Provider<CapturadorImagen>(
  (Ref ref) =>
      (GlobalKey clave) => capturarPng(clave),
);

/// Carga las fuentes del PDF de los assets de la app.
Future<FuentesPdf> cargarFuentesPdf() async => FuentesPdf(
  regular: await rootBundle.load('assets/fonts/pdf/Roboto-Regular.ttf'),
  negrita: await rootBundle.load('assets/fonts/pdf/Roboto-Bold.ttf'),
);

final cargadorFuentesPdfProvider = Provider<Future<FuentesPdf> Function()>(
  (Ref ref) => cargarFuentesPdf,
);
