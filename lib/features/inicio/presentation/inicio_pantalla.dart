import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';

class InicioPantalla extends StatelessWidget {
  const InicioPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return LiqPagina(
      titulo: context.l10n.tituloInicio,
      child: LiqEmptyState(
        icon: Icons.home_outlined,
        title: context.l10n.inicioVacioTitulo,
        message: context.l10n.inicioVacioMensaje,
        action: kDebugMode
            ? LiqButton.secondary(
                label: context.l10n.debugAbrirCatalogo,
                expanded: false,
                onPressed: () => context.push('/galeria'),
              )
            : null,
      ),
    );
  }
}
