import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_pressable.dart';

/// Control segmentado (Temporada / Amistosos, Temporada / Últimos 5).
///
/// Contenedor `surface` con borde; la opción activa va en `surfaceAlt`.
/// Cada segmento mide al menos 48 dp de alto.
class LiqSegmentedControl extends StatelessWidget {
  const LiqSegmentedControl({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
  }) : assert(options.length >= 2, 'Un control segmentado necesita 2 o más');

  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final BorderRadius outer = tokens.radius.all(tokens.radius.md);
    final BorderRadius inner = tokens.radius.all(tokens.radius.sm);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.colors.surface,
        borderRadius: outer,
        border: Border.all(color: tokens.colors.border),
      ),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < options.length; i++)
            Expanded(
              child: LiqPressable(
                selected: i == selectedIndex,
                borderRadius: inner,
                onPressed: () => onChanged(i),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: i == selectedIndex
                          ? tokens.colors.surfaceAlt
                          : Colors.transparent,
                      borderRadius: inner,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: tokens.minTapTarget - 6,
                      ),
                      child: Center(
                        // Con texto muy grande la etiqueta se achica en vez de
                        // partirse a media palabra ("Tempor-ada").
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              options[i],
                              maxLines: 1,
                              softWrap: false,
                              textAlign: TextAlign.center,
                              style: tokens.text.label.copyWith(
                                color: i == selectedIndex
                                    ? tokens.colors.textPrimary
                                    : tokens.colors.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
