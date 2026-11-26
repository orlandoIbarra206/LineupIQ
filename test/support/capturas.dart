import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_de_pruebas.dart';

/// Carpeta donde la revisión visual (etapa 7) deja las imágenes. Está dentro de
/// `build/`, así que no entra al repositorio.
const String carpetaDeCapturas = 'build/revision_visual';

/// Carga las fuentes reales de la app (Fraunces, Manrope y los íconos de
/// Material). Sin esto, las pruebas dibujan el texto como bloques y los íconos
/// como cuadros: sirve para el diseño pero no para revisar cómo se ve de verdad.
/// Se llama una vez por archivo de pruebas, en `setUpAll`.
Future<void> cargarFuentesReales() async {
  Future<void> cargar(String familia, String ruta) async {
    final Uint8List bytes = File(ruta).readAsBytesSync();
    final FontLoader cargador = FontLoader(familia)
      ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    await cargador.load();
  }

  await cargar('Fraunces', 'assets/fonts/Fraunces-Variable.ttf');
  await cargar('Manrope', 'assets/fonts/Manrope-Variable.ttf');
  // Los íconos salen del propio SDK de Flutter.
  final String sdk = Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter';
  await cargar(
    'MaterialIcons',
    '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
}

/// La imagen de lo que se ve ahora en la app (la raíz de [abrirApp]).
Future<ui.Image> imagenActual(WidgetTester tester, {double escala = 1}) async {
  final ui.Image? imagen = await tester.runAsync(() async {
    final RenderRepaintBoundary frontera =
        raizDeCaptura.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    return frontera.toImage(pixelRatio: escala);
  });
  return imagen!;
}

Future<void> _guardarPng(
  WidgetTester tester,
  ui.Image imagen,
  String nombre,
) async {
  await tester.runAsync(() async {
    final ByteData? bytes = await imagen.toByteData(
      format: ui.ImageByteFormat.png,
    );
    final File archivo = File('$carpetaDeCapturas/$nombre.png')
      ..createSync(recursive: true);
    archivo.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// Guarda una imagen PNG de lo que se ve ahora en la app, con el tamaño y el
/// tamaño de texto de la prueba en curso. Sirve como evidencia de la revisión
/// visual: se abre la imagen y se compara con el diseño.
Future<void> guardarCaptura(
  WidgetTester tester,
  String nombre, {
  double escala = 1.5,
}) async =>
    _guardarPng(tester, await imagenActual(tester, escala: escala), nombre);

/// Junta varias imágenes (una por configuración de pantalla) en una sola, una
/// al lado de la otra y con su etiqueta, para revisarlas de un vistazo.
Future<void> guardarMontaje(
  WidgetTester tester,
  String nombre,
  List<(String etiqueta, ui.Image imagen)> partes,
) async {
  const double hueco = 16;
  const double franja = 28;
  final double alto = partes
      .map(((String, ui.Image) p) => p.$2.height.toDouble())
      .reduce((double a, double b) => a > b ? a : b);
  final double ancho =
      partes.fold<double>(
        0,
        (double a, (String, ui.Image) p) => a + p.$2.width + hueco,
      ) +
      hueco;

  final ui.PictureRecorder grabador = ui.PictureRecorder();
  final ui.Canvas lienzo = ui.Canvas(grabador);
  lienzo.drawRect(
    ui.Rect.fromLTWH(0, 0, ancho, alto + franja + hueco),
    ui.Paint()..color = const ui.Color(0xFF2A2F36),
  );
  double x = hueco;
  for (final (String etiqueta, ui.Image imagen) in partes) {
    final TextPainter texto = TextPainter(
      text: TextSpan(
        text: etiqueta,
        style: const TextStyle(
          fontFamily: 'Manrope',
          fontSize: 15,
          color: ui.Color(0xFFFFFFFF),
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    texto.paint(lienzo, ui.Offset(x, 4));
    lienzo.drawImage(imagen, ui.Offset(x, franja), ui.Paint());
    x += imagen.width + hueco;
  }
  final ui.Image montaje = await tester
      .runAsync(
        () => grabador.endRecording().toImage(
          ancho.toInt(),
          (alto + franja + hueco).toInt(),
        ),
      )
      .then((ui.Image? i) => i!);
  await _guardarPng(tester, montaje, nombre);
}
