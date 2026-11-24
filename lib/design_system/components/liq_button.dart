import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_pressable.dart';

enum _LiqButtonKind { primary, secondary, danger }

/// Botón de LineupIQ. Primario = acción principal; secundario = alternativa;
/// peligro = acción destructiva (eliminar), siempre con confirmación previa.
class LiqButton extends StatelessWidget {
  const LiqButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expanded = true,
  }) : _kind = _LiqButtonKind.primary;

  const LiqButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expanded = true,
  }) : _kind = _LiqButtonKind.secondary;

  const LiqButton.danger({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expanded = true,
  }) : _kind = _LiqButtonKind.danger;

  final String label;

  /// Nulo = deshabilitado.
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expanded;
  final _LiqButtonKind _kind;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final (Color fondo, Color foreground, Color? borde) = switch (_kind) {
      _LiqButtonKind.primary => (
        tokens.colors.accent,
        tokens.colors.onAccent,
        null,
      ),
      _LiqButtonKind.secondary => (
        tokens.colors.surfaceAlt,
        tokens.colors.textPrimary,
        tokens.colors.border,
      ),
      _LiqButtonKind.danger => (
        tokens.colors.dangerTint,
        tokens.colors.dangerOnTint,
        tokens.colors.dangerOnTint.withValues(alpha: 0.5),
      ),
    };
    final BorderRadius radius = tokens.radius.all(tokens.radius.md);

    final Widget row = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: 18, color: foreground),
          SizedBox(width: tokens.space.s8),
        ],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: tokens.text.label.copyWith(color: foreground),
          ),
        ),
      ],
    );

    return LiqPressable(
      onPressed: onPressed,
      borderRadius: radius,
      minSize: Size(expanded ? 0 : tokens.minTapTarget, tokens.minTapTarget),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: radius,
          border: borde == null ? null : Border.all(color: borde),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: tokens.minTapTarget),
          child: Center(
            widthFactor: 1,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: tokens.space.s20,
                vertical: tokens.space.s12,
              ),
              child: row,
            ),
          ),
        ),
      ),
    );
  }
}
