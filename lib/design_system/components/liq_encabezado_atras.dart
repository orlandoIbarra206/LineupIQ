import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_pressable.dart';

/// Encabezado de una pantalla apilada: flecha de regreso (48 dp) y título.
class LiqEncabezadoAtras extends StatelessWidget {
  const LiqEncabezadoAtras({
    super.key,
    required this.titulo,
    required this.etiquetaVolver,
    required this.onVolver,
  });

  final String titulo;

  /// Texto para el lector de pantalla del botón de regreso ("Volver").
  final String etiquetaVolver;
  final VoidCallback onVolver;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;

    return Row(
      children: <Widget>[
        LiqPressable(
          semanticLabel: etiquetaVolver,
          onPressed: onVolver,
          borderRadius: tokens.radius.all(tokens.radius.pill),
          child: Icon(
            Icons.arrow_back,
            size: 24,
            color: tokens.colors.textPrimary,
          ),
        ),
        SizedBox(width: tokens.space.s8),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(titulo, style: tokens.text.h1),
          ),
        ),
      ],
    );
  }
}
