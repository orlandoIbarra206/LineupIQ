import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart';

/// Escala de espaciado en múltiplos de 4 px (documento maestro, 9.4).
///
/// Los nombres llevan el valor (`s16` = 16 px) porque el documento lista ocho
/// valores para diez nombres (`space-1` … `space-10`); así no hay ambigüedad.
@immutable
class LiqSpacing {
  const LiqSpacing();

  final double s4 = 4;
  final double s8 = 8;
  final double s12 = 12;
  final double s16 = 16;
  final double s20 = 20;
  final double s24 = 24;
  final double s32 = 32;
  final double s40 = 40;
}

/// Radios: crecen con el tamaño del elemento (documento maestro, 9.4).
@immutable
class LiqRadius {
  const LiqRadius();

  final double xs = 4;
  final double sm = 10;
  final double md = 14;
  final double lg = 16;
  final double xl = 20;
  final double pill = 999;

  BorderRadius all(double value) => BorderRadius.circular(value);
}

/// Duraciones de animación (documento maestro, 9.7: 150–250 ms).
@immutable
class LiqMotion {
  const LiqMotion();

  /// Pulsación de botones.
  final Duration press = const Duration(milliseconds: 90);
  final Duration fast = const Duration(milliseconds: 150);
  final Duration base = const Duration(milliseconds: 200);
  final Duration slow = const Duration(milliseconds: 250);

  /// Dibujo de una gráfica al entrar. Fuera del rango de 150–250 ms: es una
  /// animación de datos, no de control. Por confirmar.
  final Duration chart = const Duration(milliseconds: 450);
}
