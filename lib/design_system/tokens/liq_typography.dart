import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart';

import 'liq_colors.dart';

/// Estilos de texto de LineupIQ (documento maestro, 9.3).
///
/// Fraunces (serif) para títulos y cifras; Manrope para el resto. Ambas son
/// fuentes variables: el peso se aplica con `FontVariation('wght')` y, en
/// Fraunces, el eje óptico `opsz` sigue al tamaño (como hace el navegador con
/// `font-optical-sizing: auto`).
///
/// Las filas marcadas "derivado" no están en la tabla del documento; salen de
/// los mockups y deben confirmarse.
@immutable
class LiqTextStyles {
  const LiqTextStyles({
    required this.display,
    required this.h1,
    required this.h2,
    required this.body,
    required this.label,
    required this.caption,
    required this.bodyStrong,
    required this.bodySmall,
    required this.pill,
    required this.navLabel,
    required this.figureL,
    required this.figureM,
    required this.figureS,
  });

  /// Cifra principal (AVG de temporada). Fraunces 34 / 500.
  final TextStyle display;

  /// Título de pantalla. Fraunces 26 / 400.
  final TextStyle h1;

  /// Título de sección o tarjeta. Fraunces 19 / 600.
  final TextStyle h2;

  /// Texto de interfaz. Manrope 15 / 400.
  final TextStyle body;

  /// Botones y acciones. Manrope 13 / 700.
  final TextStyle label;

  /// Etiquetas en mayúsculas con espaciado ("PRÓXIMO JUEGO"). Manrope 11 / 500.
  final TextStyle caption;

  /// Derivado: nombre en una fila de lista. Manrope 15 / 600.
  final TextStyle bodyStrong;

  /// Derivado: subtítulo de fila, texto auxiliar. Manrope 13 / 400, atenuado.
  final TextStyle bodySmall;

  /// Derivado: texto de pill de estado. Manrope 12 / 700.
  final TextStyle pill;

  /// Derivado: etiqueta de la barra de navegación. Manrope 10 / 600.
  final TextStyle navLabel;

  /// Derivado: cifra grande de tarjeta. Fraunces 28 / 500.
  final TextStyle figureL;

  /// Derivado: cifra de tarjeta de métrica y marcador. Fraunces 22 / 500.
  final TextStyle figureM;

  /// Derivado: cifra en fila de lista. Fraunces 17 / 500.
  final TextStyle figureS;

  static const String _serif = 'Fraunces';
  static const String _sans = 'Manrope';

  static FontWeight _weight(int w) => FontWeight.values[(w ~/ 100) - 1];

  static TextStyle _fraunces(
    double size,
    int weight,
    Color color, {
    double? height,
  }) {
    return TextStyle(
      fontFamily: _serif,
      fontSize: size,
      fontWeight: _weight(weight),
      color: color,
      height: height,
      fontVariations: <FontVariation>[
        FontVariation('wght', weight.toDouble()),
        FontVariation('opsz', size.clamp(9, 144).toDouble()),
      ],
    );
  }

  static TextStyle _manrope(
    double size,
    int weight,
    Color color, {
    double? height,
    double? letterSpacing,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: _sans,
      fontSize: size,
      fontWeight: _weight(weight),
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontVariations: <FontVariation>[FontVariation('wght', weight.toDouble())],
      fontFeatures: tabular
          ? const <FontFeature>[FontFeature.tabularFigures()]
          : null,
    );
  }

  factory LiqTextStyles.from(LiqColors c) {
    return LiqTextStyles(
      display: _fraunces(34, 500, c.textPrimary, height: 1.1),
      h1: _fraunces(26, 400, c.textPrimary, height: 1.2),
      h2: _fraunces(19, 600, c.textPrimary, height: 1.25),
      body: _manrope(15, 400, c.textPrimary, height: 1.4),
      label: _manrope(13, 700, c.textPrimary, height: 1.2),
      caption: _manrope(11, 500, c.textMuted, height: 1.2, letterSpacing: 1.2),
      bodyStrong: _manrope(15, 600, c.textPrimary, height: 1.3),
      bodySmall: _manrope(13, 400, c.textMuted, height: 1.3),
      pill: _manrope(12, 700, c.textPrimary, height: 1.2),
      navLabel: _manrope(10, 600, c.textMuted, height: 1.2),
      figureL: _fraunces(28, 500, c.textPrimary, height: 1.1),
      figureM: _fraunces(22, 500, c.textPrimary, height: 1.1),
      figureS: _fraunces(17, 500, c.textPrimary, height: 1.1),
    );
  }

  /// Variante con cifras tabulares (solo Manrope las tiene; Fraunces no).
  TextStyle tabular(TextStyle style) {
    return style.copyWith(
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }
}
