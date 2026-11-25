import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_pressable.dart';

/// Fila de ajustes con un interruptor: título, una línea que explica qué hace y
/// el interruptor a la derecha. Toda la fila es el área táctil (mínimo 56 dp) y
/// el lector de pantalla la anuncia como un interruptor, con su estado.
class LiqFilaInterruptor extends StatelessWidget {
  const LiqFilaInterruptor({
    super.key,
    required this.titulo,
    required this.valor,
    required this.onChanged,
    this.descripcion,
  });

  final String titulo;

  /// Qué pasa al encenderlo o apagarlo.
  final String? descripcion;
  final bool valor;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final String? detalle = descripcion;

    return LiqPressable(
      toggled: valor,
      semanticLabel: detalle == null ? titulo : '$titulo. $detalle',
      onPressed: () => onChanged(!valor),
      pressScale: 0.99,
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(titulo, style: tokens.text.bodyStrong),
                    if (detalle != null) ...<Widget>[
                      SizedBox(height: tokens.space.s4),
                      Text(detalle, style: tokens.text.bodySmall),
                    ],
                  ],
                ),
              ),
              SizedBox(width: tokens.space.s16),
              _Interruptor(encendido: valor),
            ],
          ),
        ),
      ),
    );
  }
}

class _Interruptor extends StatelessWidget {
  const _Interruptor({required this.encendido});

  final bool encendido;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final Duration duracion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : tokens.motion.fast;

    return AnimatedContainer(
      duration: duracion,
      width: 52,
      height: 30,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: encendido ? tokens.colors.accent : tokens.colors.surfaceAlt,
        borderRadius: tokens.radius.all(tokens.radius.pill),
        border: Border.all(
          color: encendido ? tokens.colors.accent : tokens.colors.textMuted,
          width: 1.5,
        ),
      ),
      child: AnimatedAlign(
        duration: duracion,
        curve: Curves.easeOutCubic,
        alignment: encendido ? Alignment.centerRight : Alignment.centerLeft,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: encendido ? tokens.colors.onAccent : tokens.colors.textMuted,
            shape: BoxShape.circle,
          ),
          child: const SizedBox(width: 20, height: 20),
        ),
      ),
    );
  }
}
