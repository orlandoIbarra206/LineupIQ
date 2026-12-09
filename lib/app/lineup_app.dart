import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/l10n.dart';
import '../design_system/design_system.dart';
import '../features/ajustes/presentation/ajustes_providers.dart';
import '../features/nube/presentation/sincronizacion_view_model.dart';
import 'enrutador.dart';
import 'guardia_de_acceso.dart';

/// Raíz de la aplicación: tema oscuro único, español de México y rutas.
class LineupIqApp extends ConsumerWidget {
  const LineupIqApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'LineupIQ',
      debugShowCheckedModeBanner: false,
      theme: buildLiqTheme(),
      themeMode: ThemeMode.dark,
      locale: const Locale('es', 'MX'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(enrutadorProvider),
      // La vibración leve de los controles se enciende o apaga en Ajustes.
      builder: (BuildContext context, Widget? pantalla) => Consumer(
        builder: (BuildContext context, WidgetRef ref, Widget? hijo) {
          // Mantiene viva la copia en la nube mientras la app está en uso.
          ref.watch(sincronizacionProvider);
          return LiqHaptica(
            activa: ref.watch(vibracionActivaProvider).value ?? true,
            child: GuardiaDeAcceso(child: hijo!),
          );
        },
        child: pantalla,
      ),
    );
  }
}
