import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart';

/// Colores del sistema de diseño de LineupIQ.
///
/// Valores 1:1 con la página de tokens entregada (documento maestro, 9.2).
/// No se agregan roles ni se ajustan tonos sin aprobación del usuario.
@immutable
class LiqColors {
  const LiqColors({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.danger,
    required this.successOnTint,
    required this.dangerOnTint,
    required this.accentTint,
    required this.successTint,
    required this.dangerTint,
  });

  /// Noche de campo: fondo de la app.
  final Color background;

  /// Dugout: tarjetas y superficies elevadas.
  final Color surface;

  /// Dugout alto: superficie secundaria, segmento activo, botón secundario.
  final Color surfaceAlt;

  /// Línea de foul: bordes y separadores.
  final Color border;

  /// Tiza: texto principal.
  final Color textPrimary;

  /// Polvo del diamante: texto secundario y etiquetas.
  final Color textMuted;

  /// Cuero: acción principal y dato clave.
  final Color accent;

  /// Texto sobre el acento.
  final Color onAccent;

  /// Césped: victorias y mejoras.
  final Color success;

  /// Arcilla: derrotas y alertas.
  final Color danger;

  /// Verde más claro para TEXTO sobre `successTint` (pills). El verde base
  /// daba 4.41:1; este da 5.2:1. Aprobado por el usuario (etapa 6a).
  final Color successOnTint;

  /// Rojo más claro para TEXTO sobre `dangerTint` (pills). El rojo base daba
  /// 3.55:1; este da 5.2:1. Aprobado por el usuario (etapa 6a).
  final Color dangerOnTint;

  /// Acento al 15 % de opacidad (fondos de pills y resaltados).
  final Color accentTint;

  /// Verde al 15 % de opacidad.
  final Color successTint;

  /// Rojo al 15 % de opacidad.
  final Color dangerTint;

  /// Único tema definido: oscuro. No existe tema claro (por confirmar).
  static const LiqColors dark = LiqColors(
    background: Color(0xFF0F1519),
    surface: Color(0xFF172026),
    surfaceAlt: Color(0xFF1F2B32),
    border: Color(0xFF2A373F),
    textPrimary: Color(0xFFECE7DC),
    textMuted: Color(0xFF8C9AA1),
    accent: Color(0xFFD39B57),
    onAccent: Color(0xFF1A1208),
    success: Color(0xFF5FA383),
    danger: Color(0xFFC8624F),
    successOnTint: Color(0xFF75B094),
    dangerOnTint: Color(0xFFD68B7D),
    accentTint: Color(0x26D39B57),
    successTint: Color(0x265FA383),
    dangerTint: Color(0x26C8624F),
  );

  static LiqColors lerp(LiqColors a, LiqColors b, double t) {
    Color mix(Color x, Color y) => Color.lerp(x, y, t)!;
    return LiqColors(
      background: mix(a.background, b.background),
      surface: mix(a.surface, b.surface),
      surfaceAlt: mix(a.surfaceAlt, b.surfaceAlt),
      border: mix(a.border, b.border),
      textPrimary: mix(a.textPrimary, b.textPrimary),
      textMuted: mix(a.textMuted, b.textMuted),
      accent: mix(a.accent, b.accent),
      onAccent: mix(a.onAccent, b.onAccent),
      success: mix(a.success, b.success),
      danger: mix(a.danger, b.danger),
      successOnTint: mix(a.successOnTint, b.successOnTint),
      dangerOnTint: mix(a.dangerOnTint, b.dangerOnTint),
      accentTint: mix(a.accentTint, b.accentTint),
      successTint: mix(a.successTint, b.successTint),
      dangerTint: mix(a.dangerTint, b.dangerTint),
    );
  }
}
