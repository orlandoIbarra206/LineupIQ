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
    'successOnTint / pill verde sobre surface': (
      c.successOnTint,
      over(c.successTint, c.surface),
    ),
    'dangerOnTint / pill rojo sobre surface': (
      c.dangerOnTint,
      over(c.dangerTint, c.surface),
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

  // Hallazgo registrado: el verde y el rojo base NO sirven como texto
  // pequeño sobre `surface` (se usan solo en iconos, barras y números
  // grandes). Para texto se usan successOnTint/dangerOnTint.
  test('success y danger base sobre surface: se documenta el contraste', () {
    final double success = contrast(c.success, c.surface);
    final double danger = contrast(c.danger, c.surface);
    // ignore: avoid_print
    print('${success.toStringAsFixed(2).padLeft(6)}  success / surface');
    // ignore: avoid_print
    print('${danger.toStringAsFixed(2).padLeft(6)}  danger / surface');
    // Texto grande (≥ 18.66 px en negrita o 24 px) solo exige 3:1.
    expect(success, greaterThanOrEqualTo(3));
    expect(danger, greaterThanOrEqualTo(3));
  });
}
