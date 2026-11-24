import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_pressable.dart';

/// Un resultado de turno al bat tal como se muestra (1B, 2B, K…).
@immutable
class LiqResultOption {
  const LiqResultOption({
    required this.label,
    required this.semanticLabel,
    this.enabled = true,
  });

  /// Código corto visible, por ejemplo "1B".
  final String label;

  /// Nombre completo para el lector de pantalla, por ejemplo "Sencillo". Si la
  /// opción está deshabilitada conviene que diga por qué.
  final String semanticLabel;

  /// Con `false` solo esta opción queda deshabilitada (por ejemplo, un elevado
  /// de sacrificio sin corredor en tercera).
  final bool enabled;
}

/// Botón de resultado de la captura en vivo: la acción más tocada de la app.
/// Alto de 56 dp (cómodo con una mano y con guante), con háptica.
class LiqResultButton extends StatelessWidget {
  const LiqResultButton({
    super.key,
    required this.option,
    required this.onPressed,
    this.selected = false,
  });

  final LiqResultOption option;
  final VoidCallback? onPressed;

  /// Estado activo (por ejemplo, el resultado recién capturado).
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final BorderRadius radius = tokens.radius.all(tokens.radius.md);

    return LiqPressable(
      onPressed: onPressed,
      selected: selected,
      semanticLabel: option.semanticLabel,
      borderRadius: radius,
      haptic: true,
      pressScale: 0.95,
      minSize: const Size(48, 56),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? tokens.colors.accent : tokens.colors.surfaceAlt,
          borderRadius: radius,
          border: selected ? null : Border.all(color: tokens.colors.border),
        ),
        child: SizedBox(
          height: 56,
          child: Center(
            // El código se reduce para caber con el texto muy grande, sin
            // cortarse ni salirse del botón.
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    option.label,
                    maxLines: 1,
                    style: tokens.text.h2.copyWith(
                      color: selected
                          ? tokens.colors.onAccent
                          : tokens.colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cuadrícula de botones de resultado (4 × 2 en el diseño). Si la última fila
/// queda incompleta, sus botones se reparten todo el ancho.
class LiqResultGrid extends StatelessWidget {
  const LiqResultGrid({
    super.key,
    required this.options,
    required this.onSelected,
    this.selectedIndex,
    this.columns = 4,
    this.enabled = true,
  });

  final List<LiqResultOption> options;
  final ValueChanged<int> onSelected;
  final int? selectedIndex;
  final int columns;

  /// Con false todos los botones quedan deshabilitados (por ejemplo, mientras
  /// se guarda un turno).
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final double gap = tokens.space.s8;
    final int rows = (options.length / columns).ceil();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int r = 0; r < rows; r++) ...<Widget>[
          if (r > 0) SizedBox(height: gap),
          Row(
            children: <Widget>[
              for (
                int c = 0;
                c < math.min(columns, options.length - r * columns);
                c++
              ) ...<Widget>[
                if (c > 0) SizedBox(width: gap),
                Expanded(
                  child: LiqResultButton(
                    option: options[r * columns + c],
                    selected: selectedIndex == r * columns + c,
                    onPressed: enabled && options[r * columns + c].enabled
                        ? () => onSelected(r * columns + c)
                        : null,
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
