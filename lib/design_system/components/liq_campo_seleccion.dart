import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_pressable.dart';

/// Campo que se ve como un campo de texto pero se rellena tocándolo (fecha,
/// hora, o una fila de resumen que abre otra pantalla).
///
/// El lector de pantalla lo anuncia como botón: "Etiqueta: valor".
class LiqCampoSeleccion extends StatelessWidget {
  const LiqCampoSeleccion({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.icon = Icons.chevron_right,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final BorderRadius radius = tokens.radius.all(tokens.radius.md);

    return LiqPressable(
      onPressed: onTap,
      semanticLabel: '$label: $value',
      borderRadius: radius,
      pressScale: 0.99,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.colors.surface,
            borderRadius: radius,
            border: Border.all(color: tokens.colors.border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: tokens.space.s16,
                vertical: tokens.space.s12,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(label, style: tokens.text.bodySmall),
                        SizedBox(height: tokens.space.s4),
                        Text(value, style: tokens.text.body),
                      ],
                    ),
                  ),
                  SizedBox(width: tokens.space.s12),
                  Icon(icon, size: 22, color: tokens.colors.textMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
