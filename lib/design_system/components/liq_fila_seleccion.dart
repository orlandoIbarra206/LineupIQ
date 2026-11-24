import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_player_row.dart';
import 'liq_pressable.dart';

/// Fila con casilla para marcar o desmarcar (asistencia de un jugador).
/// Toda la fila es el área táctil (mínimo 56 dp de alto).
class LiqFilaSeleccion extends StatelessWidget {
  const LiqFilaSeleccion({
    super.key,
    required this.name,
    required this.subtitle,
    required this.selected,
    required this.onChanged,
    this.showDivider = true,
  });

  final String name;
  final String subtitle;
  final bool selected;
  final ValueChanged<bool> onChanged;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;

    return LiqPressable(
      selected: selected,
      semanticLabel: '$name, $subtitle',
      onPressed: () => onChanged(!selected),
      pressScale: 0.99,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: showDivider
                ? Border(bottom: BorderSide(color: tokens.colors.border))
                : null,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: tokens.space.s4,
                vertical: tokens.space.s8,
              ),
              child: Row(
                children: <Widget>[
                  LiqAvatar(name: name),
                  SizedBox(width: tokens.space.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(name, style: tokens.text.bodyStrong),
                        SizedBox(height: tokens.space.s4),
                        Text(subtitle, style: tokens.text.bodySmall),
                      ],
                    ),
                  ),
                  SizedBox(width: tokens.space.s12),
                  _Casilla(marcada: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Casilla extends StatelessWidget {
  const _Casilla({required this.marcada});

  final bool marcada;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final bool reducir = MediaQuery.disableAnimationsOf(context);
    return AnimatedContainer(
      duration: reducir ? Duration.zero : tokens.motion.fast,
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: marcada ? tokens.colors.accent : Colors.transparent,
        borderRadius: tokens.radius.all(tokens.radius.sm),
        border: Border.all(
          color: marcada ? tokens.colors.accent : tokens.colors.textMuted,
          width: 1.5,
        ),
      ),
      child: marcada
          ? Icon(Icons.check, size: 18, color: tokens.colors.onAccent)
          : null,
    );
  }
}
