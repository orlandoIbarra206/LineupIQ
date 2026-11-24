import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';

class EquipoPantalla extends StatelessWidget {
  const EquipoPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return LiqPagina(
      titulo: context.l10n.tituloEquipo,
      child: LiqEmptyState(
        icon: Icons.groups_outlined,
        title: context.l10n.equipoVacioTitulo,
        message: context.l10n.equipoVacioMensaje,
      ),
    );
  }
}
