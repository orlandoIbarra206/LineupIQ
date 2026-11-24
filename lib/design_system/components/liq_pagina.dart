import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';

/// Página de una pestaña: título de pantalla (h1) y contenido, dentro de las
/// zonas seguras. El ancho del contenido se limita para pantallas grandes.
class LiqPagina extends StatelessWidget {
  const LiqPagina({super.key, required this.titulo, required this.child});

  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              tokens.space.s20,
              tokens.space.s24,
              tokens.space.s20,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text(titulo, style: tokens.text.h1),
                ),
                SizedBox(height: tokens.space.s16),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
