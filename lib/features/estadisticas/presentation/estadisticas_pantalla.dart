import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';

class EstadisticasPantalla extends StatelessWidget {
  const EstadisticasPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return LiqPagina(
      titulo: context.l10n.tituloStats,
      child: LiqEmptyState(
        icon: Icons.bar_chart_outlined,
        title: context.l10n.statsVacioTitulo,
        message: context.l10n.statsVacioMensaje,
      ),
    );
  }
}
