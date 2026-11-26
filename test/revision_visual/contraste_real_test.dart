import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/app/enrutador.dart';
import 'package:lineupiq/app/lineup_app.dart';
import 'package:lineupiq/app/rutas.dart';

import '../support/app_de_pruebas.dart';
import '../support/capturas.dart';

/// El contraste que de verdad se ve en pantalla, medido sobre los píxeles.
///
/// La guía `textContrastGuideline` de Flutter muestrea a 1× y marca como falla
/// el texto fino y chico (11 a 13 px) porque el suavizado mezcla el color del
/// texto con el del fondo: da colores que no son los del diseño. Aquí se dibuja
/// la pantalla a 3×, se toma el fondo más frecuente del texto y el píxel de
/// mayor contraste (el trazo completo) y se calcula la razón WCAG. El mínimo AA
/// para texto normal es 4.5.
double _luminancia(int r, int g, int b) {
  double canal(int c) {
    final double v = c / 255;
    return v <= 0.03928
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4) as double;
  }

  return 0.2126 * canal(r) + 0.7152 * canal(g) + 0.0722 * canal(b);
}

double _razon(double a, double b) {
  final double claro = math.max(a, b);
  final double oscuro = math.min(a, b);
  return (claro + 0.05) / (oscuro + 0.05);
}

/// La razón de contraste entre el fondo y el texto de [finder].
Future<double> contrasteReal(WidgetTester tester, Finder finder) async {
  const double escala = 3;
  final ui.Image imagen = await imagenActual(tester, escala: escala);
  final ByteData datos = (await tester.runAsync<ByteData?>(
    () => imagen.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  final Rect r = tester.getRect(finder);
  final int x0 = (r.left * escala).floor().clamp(0, imagen.width - 1);
  final int x1 = (r.right * escala).ceil().clamp(0, imagen.width);
  final int y0 = (r.top * escala).floor().clamp(0, imagen.height - 1);
  final int y1 = (r.bottom * escala).ceil().clamp(0, imagen.height);

  final Map<int, int> frecuencia = <int, int>{};
  for (int y = y0; y < y1; y++) {
    for (int x = x0; x < x1; x++) {
      final int i = (y * imagen.width + x) * 4;
      final int color =
          (datos.getUint8(i) << 16) |
          (datos.getUint8(i + 1) << 8) |
          datos.getUint8(i + 2);
      frecuencia[color] = (frecuencia[color] ?? 0) + 1;
    }
  }
  final int fondo = frecuencia.entries
      .reduce(
        (MapEntry<int, int> a, MapEntry<int, int> b) =>
            a.value >= b.value ? a : b,
      )
      .key;
  final double lFondo = _luminancia(
    (fondo >> 16) & 255,
    (fondo >> 8) & 255,
    fondo & 255,
  );
  double mejor = 1;
  for (final int color in frecuencia.keys) {
    final double l = _luminancia(
      (color >> 16) & 255,
      (color >> 8) & 255,
      color & 255,
    );
    mejor = math.max(mejor, _razon(lFondo, l));
  }
  return mejor;
}

void main() {
  setUpAll(cargarFuentesReales);

  Future<void> ir(WidgetTester tester, String ruta) async {
    ProviderScope.containerOf(tester.element(find.byType(LineupIqApp)))
        .read(enrutadorProvider)
        .go(ruta);
    await tester.pumpAndSettle();
    await esperarDatos(tester);
  }

  testApp('el texto chico y atenuado cumple AA (4.5:1) de verdad', (
    tester,
  ) async {
    await abrirApp(tester, conEquipo: true, tamano: const Size(384, 832));

    // Etiqueta de la barra inferior (10 px) y texto auxiliar (13 px).
    final Map<String, Finder> inicio = <String, Finder>{
      'etiqueta de la barra (10 px)': find.descendant(
        of: find.byType(Scaffold),
        matching: find.text('Juegos'),
      ),
      'texto auxiliar (13 px)': find.textContaining('Cuando programes'),
    };
    for (final MapEntry<String, Finder> e in inicio.entries) {
      final double c = await contrasteReal(tester, e.value.first);
      debugPrint('MEDIDO ${e.key}: ${c.toStringAsFixed(2)}');
      expect(c, greaterThanOrEqualTo(4.5), reason: e.key);
    }

    // Título de sección en mayúsculas (11 px) en Ajustes.
    await ir(tester, Rutas.ajustes);
    final double s = await contrasteReal(tester, find.text('SESIÓN'));
    debugPrint('MEDIDO título de sección (11 px): ${s.toStringAsFixed(2)}');
    expect(s, greaterThanOrEqualTo(4.5), reason: 'título de sección (11 px)');
  });
}
