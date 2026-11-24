import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_card.dart';

/// Énfasis de una tarjeta de métrica.
enum LiqMetricEmphasis {
  /// Cifra en color de texto principal.
  none,

  /// Cifra en acento (el dato clave de la pantalla).
  value,

  /// Fondo tintado de acento y cifra en acento (por ejemplo, OPS).
  tinted,
}

/// Etiqueta en mayúsculas + cifra en serif. Un valor sin datos se muestra "—".
class LiqMetricCard extends StatelessWidget {
  const LiqMetricCard({
    super.key,
    required this.label,
    required this.value,
    this.emphasis = LiqMetricEmphasis.none,
  });

  final String label;
  final String value;
  final LiqMetricEmphasis emphasis;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final bool accent = emphasis != LiqMetricEmphasis.none;

    return MergeSemantics(
      child: LiqCard(
        color: emphasis == LiqMetricEmphasis.tinted
            ? Color.alphaBlend(tokens.colors.accentTint, tokens.colors.surface)
            : null,
        padding: EdgeInsets.symmetric(
          horizontal: tokens.space.s12,
          vertical: tokens.space.s12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(label.toUpperCase(), style: tokens.text.caption),
            SizedBox(height: tokens.space.s8),
            Text(
              value,
              style: tokens.text.figureM.copyWith(
                color: accent ? tokens.colors.accent : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
