import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../design_system/design_system.dart';
import '../design_system/gallery/component_gallery.dart';

/// Raíz de la aplicación. Tema oscuro único.
///
/// Etapa 4: solo existe el sistema de diseño. En debug se abre la galería de
/// componentes; en release, una pantalla mínima sin datos de ejemplo.
class LineupIqApp extends StatelessWidget {
  const LineupIqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LineupIQ',
      debugShowCheckedModeBanner: false,
      theme: buildLiqTheme(),
      themeMode: ThemeMode.dark,
      home: kDebugMode ? const ComponentGallery() : const _Placeholder(),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    return Scaffold(
      body: Center(child: Text('LineupIQ', style: tokens.text.h1)),
    );
  }
}
