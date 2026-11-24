import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_pressable.dart';

/// Tarjeta: superficie con borde de 1 px, sin sombra (documento maestro, 9.4).
class LiqCard extends StatelessWidget {
  const LiqCard({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  /// Fondo alterno (por ejemplo un tinte de acento). Por omisión, `surface`.
  final Color? color;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final BorderRadius radius = tokens.radius.all(tokens.radius.lg);

    final Widget card = DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? tokens.colors.surface,
        borderRadius: radius,
        border: Border.all(color: tokens.colors.border),
      ),
      child: Padding(
        padding: padding ?? EdgeInsets.all(tokens.space.s16),
        child: child,
      ),
    );

    if (onTap == null) return card;
    return LiqPressable(
      onPressed: onTap,
      semanticLabel: semanticLabel,
      borderRadius: radius,
      pressScale: 0.985,
      child: card,
    );
  }
}
