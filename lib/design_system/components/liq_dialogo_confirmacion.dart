import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_button.dart';

/// Pide confirmación antes de una acción que no se puede deshacer (o que
/// quita algo de la vista). Devuelve `true` solo si la persona confirma;
/// cerrar el cuadro o tocar fuera cuenta como cancelar.
///
/// Con [peligro] el botón de confirmar usa el estilo destructivo.
Future<bool> mostrarDialogoConfirmacion(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  required String etiquetaConfirmar,
  required String etiquetaCancelar,
  bool peligro = false,
}) async {
  final bool? confirmado = await showDialog<bool>(
    context: context,
    builder: (BuildContext contextoDialogo) {
      final LiqTokens tokens = contextoDialogo.liq;
      return AlertDialog(
        backgroundColor: tokens.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: tokens.radius.all(tokens.radius.xl),
          side: BorderSide(color: tokens.colors.border),
        ),
        titleTextStyle: tokens.text.h2,
        contentTextStyle: tokens.text.body.copyWith(
          color: tokens.colors.textMuted,
        ),
        title: Text(titulo),
        content: Text(mensaje),
        actionsOverflowAlignment: OverflowBarAlignment.end,
        actions: <Widget>[
          LiqButton.secondary(
            label: etiquetaCancelar,
            expanded: false,
            onPressed: () => Navigator.of(contextoDialogo).pop(false),
          ),
          if (peligro)
            LiqButton.danger(
              label: etiquetaConfirmar,
              expanded: false,
              onPressed: () => Navigator.of(contextoDialogo).pop(true),
            )
          else
            LiqButton.primary(
              label: etiquetaConfirmar,
              expanded: false,
              onPressed: () => Navigator.of(contextoDialogo).pop(true),
            ),
        ],
      );
    },
  );
  return confirmado ?? false;
}
