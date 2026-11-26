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
    this.semanticLabel,
  });

  final String label;
  final String value;
  final LiqMetricEmphasis emphasis;

  /// Lo que lee el lector de pantalla cuando la etiqueta visible es una sigla
  /// ("AVG", "RBI"): por ejemplo "Promedio de bateo .312". Por omisión se lee
  /// la etiqueta seguida de la cifra.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final bool accent = emphasis != LiqMetricEmphasis.none;

    final Widget tarjeta = LiqCard(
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
          // Igual que la cifra: con texto muy grande la etiqueta se achica en
          // vez de partirse a media palabra ("RÉCOR-D").
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              softWrap: false,
              style: tokens.text.caption,
            ),
          ),
          SizedBox(height: tokens.space.s8),
          // La cifra se reduce si no cabe (texto muy grande, tarjetas
          // angostas) en vez de partirse en dos líneas.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: tokens.text.figureM.copyWith(
                color: accent ? tokens.colors.accent : null,
              ),
            ),
          ),
        ],
      ),
    );

    final String? lectura = semanticLabel;
    if (lectura == null) return MergeSemantics(child: tarjeta);
    return Semantics(
      container: true,
      label: lectura,
      excludeSemantics: true,
      child: tarjeta,
    );
  }
}
