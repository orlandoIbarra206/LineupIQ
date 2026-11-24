import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/l10n.dart';
import '../design_system/design_system.dart';

/// Marco de las 5 pestañas: contenido de la pestaña activa + barra inferior.
/// Cada pestaña conserva su estado al cambiar de una a otra.
class EstructuraConNavegacion extends StatelessWidget {
  const EstructuraConNavegacion({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: LiqNavBar(
        items: <LiqNavItem>[
          LiqNavItem(icon: Icons.home_outlined, label: context.l10n.navInicio),
          LiqNavItem(
            icon: Icons.sports_baseball_outlined,
            label: context.l10n.navJuegos,
          ),
          LiqNavItem(
            icon: Icons.groups_outlined,
            label: context.l10n.navEquipo,
          ),
          LiqNavItem(
            icon: Icons.bar_chart_outlined,
            label: context.l10n.navStats,
          ),
          LiqNavItem(
            icon: Icons.format_list_numbered,
            label: context.l10n.navLineup,
          ),
        ],
        currentIndex: shell.currentIndex,
        onTap: (int i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
      ),
    );
  }
}
