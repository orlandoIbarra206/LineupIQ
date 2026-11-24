import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/l10n.dart';
import '../design_system/design_system.dart';
import 'enrutador.dart';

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
    );
  }
}
