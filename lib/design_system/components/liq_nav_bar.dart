import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_pressable.dart';

/// Un destino de la barra de navegación.
@immutable
class LiqNavItem {
  const LiqNavItem({required this.icon, required this.label});

  /// Ícono de contorno.
  final IconData icon;
  final String label;
}

/// Barra de navegación inferior: ícono de contorno + etiqueta de 10.
/// La pestaña activa va en acento; las demás, atenuadas.
class LiqNavBar extends StatelessWidget {
  const LiqNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<LiqNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.colors.background,
        border: Border(top: BorderSide(color: tokens.colors.border)),
      ),
      child: SafeArea(
        top: false,
        // El texto de las etiquetas se limita a 1.3× para que las cinco
        // pestañas no se rompan con texto grande del sistema.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Row(
            children: <Widget>[
              for (int i = 0; i < items.length; i++)
                Expanded(
                  child: _NavDestination(
                    item: items[i],
                    selected: i == currentIndex,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavDestination extends StatelessWidget {
  const _NavDestination({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final LiqNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final Color color = selected
        ? tokens.colors.accent
        : tokens.colors.textMuted;

    return LiqPressable(
      selected: selected,
      semanticLabel: item.label,
      onPressed: onTap,
      pressScale: 0.94,
      minSize: const Size(48, 56),
      child: ExcludeSemantics(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: tokens.space.s8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(item.icon, size: 24, color: color),
              SizedBox(height: tokens.space.s4),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tokens.text.navLabel.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
