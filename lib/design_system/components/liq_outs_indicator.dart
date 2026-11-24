import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';

/// Tres puntos de outs: llenos en acento, vacíos con contorno.
class LiqOutsIndicator extends StatelessWidget {
  const LiqOutsIndicator({super.key, required this.outs, this.total = 3})
    : assert(outs >= 0 && outs <= total, 'outs fuera de rango');

  final int outs;
  final int total;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      label: 'Outs',
      value: '$outs de $total',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (int i = 0; i < total; i++) ...<Widget>[
              if (i > 0) SizedBox(width: tokens.space.s8),
              AnimatedContainer(
                duration: reduceMotion ? Duration.zero : tokens.motion.fast,
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < outs ? tokens.colors.accent : Colors.transparent,
                  border: Border.all(
                    color: i < outs
                        ? tokens.colors.accent
                        : tokens.colors.border,
                    width: 1.5,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
