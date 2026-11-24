import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';

class JuegosPantalla extends StatelessWidget {
  const JuegosPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return LiqPagina(
      titulo: context.l10n.tituloJuegos,
      child: LiqEmptyState(
        icon: Icons.sports_baseball_outlined,
        title: context.l10n.juegosVacioTitulo,
        message: context.l10n.juegosVacioMensaje,
      ),
    );
  }
}
