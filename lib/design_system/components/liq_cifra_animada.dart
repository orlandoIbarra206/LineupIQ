import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';

/// Una cifra (marcador, carreras) que se anima cuando cambia: la nueva entra
/// con un fundido y un leve desplazamiento. Con "reducir movimiento" cambia
/// de golpe.
class LiqCifraAnimada extends StatelessWidget {
  const LiqCifraAnimada({super.key, required this.valor, this.style});

  final int valor;

  /// Estilo del texto. Por omisión, `figureL` de los tokens.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final bool reducir = MediaQuery.disableAnimationsOf(context);

    return AnimatedSwitcher(
      duration: reducir ? Duration.zero : tokens.motion.base,
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (Widget hijo, Animation<double> animacion) {
        return FadeTransition(
          opacity: animacion,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.25),
              end: Offset.zero,
            ).animate(animacion),
            child: hijo,
          ),
        );
      },
      child: Text(
        '$valor',
        key: ValueKey<int>(valor),
        style: style ?? tokens.text.figureL,
      ),
    );
  }
}
