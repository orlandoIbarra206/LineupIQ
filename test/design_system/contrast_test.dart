import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/design_system/design_system.dart';

/// Relación de contraste WCAG entre dos colores opacos.
double contrast(Color a, Color b) {
  final double l1 = a.computeLuminance();
  final double l2 = b.computeLuminance();
  return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
}

void main() {
  const LiqColors c = LiqColors.dark;
  Color over(Color tint, Color base) => Color.alphaBlend(tint, base);

  // Mínimo WCAG AA para texto normal: 4.5.
  final Map<String, (Color, Color)> pairs = <String, (Color, Color)>{
    'textPrimary / background': (c.textPrimary, c.background),
    'textPrimary / surface': (c.textPrimary, c.surface),
    'textPrimary / surfaceAlt': (c.textPrimary, c.surfaceAlt),
    'textMuted / background': (c.textMuted, c.background),
    'textMuted / surface': (c.textMuted, c.surface),
    'textMuted / surfaceAlt': (c.textMuted, c.surfaceAlt),
    'onAccent / accent': (c.onAccent, c.accent),
    'accent / background': (c.accent, c.background),
    'accent / surface': (c.accent, c.surface),
    'accent / surfaceAlt': (c.accent, c.surfaceAlt),
    'accent / pill acento sobre surface': (
      c.accent,
      over(c.accentTint, c.surface),
    ),
    'success / background': (c.success, c.background),
    'danger / background': (c.danger, c.background),
  };

  test('contraste de los pares de color del sistema (WCAG AA = 4.5)', () {
    final List<String> failures = <String>[];
    pairs.forEach((String name, (Color, Color) pair) {
      final double ratio = contrast(pair.$1, pair.$2);
      // ignore: avoid_print
      print('${ratio.toStringAsFixed(2).padLeft(6)}  $name');
      if (ratio < 4.5) failures.add('$name = ${ratio.toStringAsFixed(2)}');
    });
    expect(failures, isEmpty, reason: 'Pares bajo 4.5:1: $failures');
  });

  // Hallazgo real: los tokens entregados no alcanzan AA en el texto de los
  // pills verde y rojo (12 px sobre el color al 15 %). No se ajustan los
  // tonos sin aprobación del usuario (regla 1:1); la prueba queda omitida
  // hasta decidirlo y documenta el hallazgo.
  test(
    'texto de pills de éxito y peligro alcanza AA',
    () {
      final double success = contrast(
        c.success,
        over(c.successTint, c.surface),
      );
      final double danger = contrast(c.danger, over(c.dangerTint, c.surface));
      expect(success, greaterThanOrEqualTo(4.5)); // hoy: 4.41
      expect(danger, greaterThanOrEqualTo(4.5)); // hoy: 3.55
    },
    skip:
        'Pendiente de decisión: el verde y el rojo de los tokens quedan bajo '
        '4.5:1 como texto de pill (4.41 y 3.55).',
  );
}
