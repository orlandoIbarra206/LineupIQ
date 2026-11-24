import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/l10n.dart';
import '../design_system/design_system.dart';
import 'proveedores.dart';

/// Pantalla mientras se abre la base de datos.
class CargandoPantalla extends StatelessWidget {
  const CargandoPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(context.l10n.appNombre, style: context.liq.text.h1),
      ),
    );
  }
}

/// La base de datos no se pudo abrir.
class ErrorDatosPantalla extends ConsumerWidget {
  const ErrorDatosPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: LiqEmptyState(
          icon: Icons.error_outline,
          title: context.l10n.errorAbrirDatosTitulo,
          message: context.l10n.errorAbrirDatosMensaje,
          action: LiqButton.primary(
            label: context.l10n.botonReintentar,
            expanded: false,
            onPressed: () => ref.invalidate(equipoActivoProvider),
          ),
        ),
      ),
    );
  }
}
