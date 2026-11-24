import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';

class LineupPantalla extends StatelessWidget {
  const LineupPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return LiqPagina(
      titulo: context.l10n.tituloLineup,
      child: LiqEmptyState(
        icon: Icons.format_list_numbered,
        title: context.l10n.lineupVacioTitulo,
        message: context.l10n.lineupVacioMensaje,
      ),
    );
  }
}
