import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';

/// Tono semántico de un pill: verde = victoria/mejora, rojo = derrota/alerta,
/// acento = dato clave, neutro = informativo.
enum LiqPillTone { success, danger, accent, neutral }

/// Pill de estado: texto en color semántico sobre ese color al 15 %.
class LiqStatusPill extends StatelessWidget {
  const LiqStatusPill({super.key, required this.label, required this.tone});

  final String label;
  final LiqPillTone tone;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final (Color foreground, Color background) = switch (tone) {
      LiqPillTone.success => (
        tokens.colors.successOnTint,
        tokens.colors.successTint,
      ),
      LiqPillTone.danger => (
        tokens.colors.dangerOnTint,
        tokens.colors.dangerTint,
      ),
      LiqPillTone.accent => (tokens.colors.accent, tokens.colors.accentTint),
      LiqPillTone.neutral => (
        tokens.colors.textMuted,
        tokens.colors.surfaceAlt,
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: tokens.radius.all(tokens.radius.pill),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: tokens.space.s12,
          vertical: tokens.space.s4,
        ),
        child: Text(label, style: tokens.text.pill.copyWith(color: foreground)),
      ),
    );
  }
}
