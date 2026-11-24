import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_pressable.dart';

/// Iniciales para un avatar: primera letra de las dos primeras palabras.
String liqInitials(String name) {
  final List<String> parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((String p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  final String first = String.fromCharCode(parts.first.runes.first);
  if (parts.length == 1) return first.toUpperCase();
  final String second = String.fromCharCode(parts[1].runes.first);
  return (first + second).toUpperCase();
}

/// Avatar circular con iniciales en acento sobre `surfaceAlt`.
class LiqAvatar extends StatelessWidget {
  const LiqAvatar({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.colors.surfaceAlt,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              liqInitials(name),
              style: tokens.text.label.copyWith(
                color: tokens.colors.accent,
                fontSize: size * 0.34,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fila de lista: avatar, nombre, subtítulo y una cifra a la derecha.
///
/// Separador inferior de 1 px. Si [onTap] es nulo, no es interactiva.
class LiqPlayerRow extends StatelessWidget {
  const LiqPlayerRow({
    super.key,
    required this.name,
    required this.subtitle,
    this.trailing,
    this.trailingSemanticLabel,
    this.highlightTrailing = false,
    this.showDivider = true,
    this.onTap,
  });

  final String name;
  final String subtitle;

  /// Cifra a la derecha (por ejemplo AVG). Nulo = no se muestra nada.
  final String? trailing;

  /// Cómo se lee la cifra de la derecha ("AVG .312"). Por omisión se lee tal
  /// cual.
  final String? trailingSemanticLabel;

  /// Resalta la cifra en acento (el mejor del equipo).
  final bool highlightTrailing;

  /// Separador inferior de 1 px. Se oculta en la última fila de una tarjeta.
  final bool showDivider;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;

    final Widget row = DecoratedBox(
      decoration: BoxDecoration(
        border: showDivider
            ? Border(bottom: BorderSide(color: tokens.colors.border))
            : null,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: tokens.space.s4,
          vertical: tokens.space.s12,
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
            if (trailing != null) ...<Widget>[
              SizedBox(width: tokens.space.s12),
              Text(
                trailing!,
                style: tokens.text.figureS.copyWith(
                  color: highlightTrailing ? tokens.colors.accent : null,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    final String? cifra = trailingSemanticLabel ?? trailing;
    if (onTap == null) return MergeSemantics(child: row);
    return LiqPressable(
      onPressed: onTap,
      semanticLabel: cifra == null
          ? '$name, $subtitle'
          : '$name, $subtitle, $cifra',
      pressScale: 0.99,
      // La etiqueta ya dice todo: el texto de la fila no se lee dos veces.
      child: ExcludeSemantics(child: row),
    );
  }
}
