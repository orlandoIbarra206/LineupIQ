import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/capturas.dart';

/// Dibuja el logo de LineupIQ (un diamante de béisbol con "IQ") y genera:
///
/// - `icon.png` e `imagen1.png` (1024 × 1024) en la raíz: la tienda usa la
///   primera imagen como ícono de la ficha,
/// - los íconos de Android (el clásico y el adaptable) en `android/app/src/main/res`.
///
/// Usa los colores y la fuente del sistema de diseño. No forma parte de la
/// suite normal; se corre a propósito con
///
///     $env:GENERAR_MARCA = '1'; flutter test test/marca
const Color _fondo = Color(0xFF0F1519);
const Color _acento = Color(0xFFD39B57);
const Color _texto = Color(0xFFECE7DC);

/// Pinta el logo centrado en un lienzo de [lado] píxeles. [escala] es qué parte
/// del lienzo ocupa el diamante (el ícono adaptable de Android necesita margen:
/// el sistema recorta los bordes).
void _logo(ui.Canvas lienzo, double lado, {required double escala}) {
  final Offset centro = Offset(lado / 2, lado / 2);
  final double radio = lado * escala / 2;

  // Los cuatro vértices del diamante: segunda arriba, primera a la derecha,
  // home abajo y tercera a la izquierda.
  final List<Offset> bases = <Offset>[
    centro + Offset(0, -radio),
    centro + Offset(radio, 0),
    centro + Offset(0, radio),
    centro + Offset(-radio, 0),
  ];
  final ui.Path diamante = ui.Path()..addPolygon(bases, true);
  lienzo.drawPath(diamante, ui.Paint()..color = const Color(0xFF172026));
  lienzo.drawPath(
    diamante,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = radio * 0.085
      ..strokeJoin = ui.StrokeJoin.round
      ..color = _acento,
  );

  // Cada base es un cuadrito girado; home, en color claro.
  final double base = radio * 0.15;
  for (int i = 0; i < bases.length; i++) {
    lienzo
      ..save()
      ..translate(bases[i].dx, bases[i].dy)
      ..rotate(math.pi / 4)
      ..drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromCenter(center: Offset.zero, width: base, height: base),
          ui.Radius.circular(base * 0.15),
        ),
        ui.Paint()..color = i == 2 ? _texto : _acento,
      )
      ..restore();
  }

  final TextPainter iq = TextPainter(
    text: TextSpan(
      text: 'IQ',
      style: TextStyle(
        fontFamily: 'Fraunces',
        fontSize: radio * 0.78,
        fontWeight: FontWeight.w700,
        fontVariations: const <ui.FontVariation>[ui.FontVariation('wght', 700)],
        color: _texto,
        height: 1,
      ),
    ),
    textDirection: ui.TextDirection.ltr,
  )..layout();
  iq.paint(lienzo, centro - Offset(iq.width / 2, iq.height / 2));
}

Future<void> _guardar(
  String ruta,
  int lado, {
  required bool conFondo,
  required double escala,
  double redondeo = 0,
}) async {
  final ui.PictureRecorder grabador = ui.PictureRecorder();
  final ui.Canvas lienzo = ui.Canvas(grabador);
  if (conFondo) {
    lienzo.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(0, 0, lado.toDouble(), lado.toDouble()),
        ui.Radius.circular(lado * redondeo),
      ),
      ui.Paint()..color = _fondo,
    );
  }
  _logo(lienzo, lado.toDouble(), escala: escala);
  final ui.Image imagen = await grabador.endRecording().toImage(lado, lado);
  final ByteData? png = await imagen.toByteData(format: ui.ImageByteFormat.png);
  File(ruta)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  final bool activo = Platform.environment['GENERAR_MARCA'] == '1';

  testWidgets('genera el logo y los íconos', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await cargarFuentesReales();
      await _guardar('icon.png', 1024, conFondo: true, escala: 0.74);
      File('icon.png').copySync('imagen1.png');

      const String res = 'android/app/src/main/res';
      // Densidad → lado del ícono clásico (48 dp) y de la capa adaptable
      // (108 dp).
      const Map<String, (int, int)> densidades = <String, (int, int)>{
        'mdpi': (48, 108),
        'hdpi': (72, 162),
        'xhdpi': (96, 216),
        'xxhdpi': (144, 324),
        'xxxhdpi': (192, 432),
      };
      for (final MapEntry<String, (int, int)> d in densidades.entries) {
        await _guardar(
          '$res/mipmap-${d.key}/ic_launcher.png',
          d.value.$1,
          conFondo: true,
          escala: 0.76,
          redondeo: 0.2,
        );
        // La capa de adelante, sobre transparente y dentro de la zona segura.
        await _guardar(
          '$res/mipmap-${d.key}/ic_launcher_foreground.png',
          d.value.$2,
          conFondo: false,
          escala: 0.52,
        );
      }
    });
  }, skip: !activo);
}
