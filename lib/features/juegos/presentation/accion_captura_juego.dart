import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/rutas.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../captura/presentation/captura_acciones_view_model.dart';

/// Abre la captura en vivo de [juego]. Si todavía está programado lo inicia
/// primero; sin orden al bat explica qué falta y ofrece armarlo.
Future<void> abrirCaptura(
  BuildContext context,
  WidgetRef ref,
  Juego juego,
) async {
  if (juego.estado == EstadoJuego.enCurso) {
    context.push(Rutas.captura(juego.id));
    return;
  }

  final ResultadoIniciar resultado = await ref
      .read(capturaAccionesProvider.notifier)
      .iniciar(juego.id);
  if (!context.mounted) return;
  final AppLocalizations l10n = context.l10n;

  switch (resultado) {
    case ResultadoIniciar.ok:
      context.push(Rutas.captura(juego.id));
    case ResultadoIniciar.sinOrden:
      final bool armar = await mostrarDialogoConfirmacion(
        context,
        titulo: l10n.sinOrdenTitulo,
        mensaje: l10n.sinOrdenMensaje,
        etiquetaConfirmar: l10n.botonArmarOrden,
        etiquetaCancelar: l10n.botonCancelar,
      );
      if (armar && context.mounted) context.push(Rutas.juegoEditar(juego.id));
    case ResultadoIniciar.error:
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.errorIniciarJuego)));
  }
}

/// Texto del botón que abre la captura: "Iniciar" o "Continuar".
String etiquetaAccionCaptura(AppLocalizations l10n, EstadoJuego estado) =>
    estado == EstadoJuego.enCurso ? l10n.botonContinuar : l10n.botonIniciar;
