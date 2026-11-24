import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';

/// Estado vacío: se muestra cuando aún no hay datos. Explica qué verás aquí
/// y, si aplica, ofrece la acción que lo llena. Nunca rellena con datos falsos.
class LiqEmptyState extends StatelessWidget {
  const LiqEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;

  /// Botón de acción opcional (por ejemplo, "Nuevo juego").
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;

    // Centrado cuando cabe; con texto muy grande se desplaza en vez de
    // desbordarse.
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: EdgeInsets.all(tokens.space.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ExcludeSemantics(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tokens.colors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: tokens.colors.border),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(tokens.space.s20),
                      child: Icon(icon, size: 32, color: tokens.colors.accent),
                    ),
                  ),
                ),
                SizedBox(height: tokens.space.s20),
                Text(title, style: tokens.text.h2, textAlign: TextAlign.center),
                SizedBox(height: tokens.space.s8),
                Text(
                  message,
                  style: tokens.text.body.copyWith(
                    color: tokens.colors.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (action != null) ...<Widget>[
                  SizedBox(height: tokens.space.s24),
                  action!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
