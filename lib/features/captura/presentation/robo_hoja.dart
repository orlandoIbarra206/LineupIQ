import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../domain/vista_captura.dart';
import 'captura_acciones_view_model.dart';
import 'etiquetas_captura.dart';

/// Abre la hoja para anotar un robo de base: quién intenta robar y si llegó o
/// fue out. Un robo no es un turno al bat.
Future<void> mostrarHojaRobo(
  BuildContext context, {
  required VistaCaptura vista,
  required Map<String, Jugador> jugadores,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.liq.colors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.liq.radius.xl),
      ),
      side: BorderSide(color: context.liq.colors.border),
    ),
    builder: (BuildContext _) => _HojaRobo(vista: vista, jugadores: jugadores),
  );
}

class _HojaRobo extends ConsumerWidget {
  const _HojaRobo({required this.vista, required this.jugadores});

  final VistaCaptura vista;
  final Map<String, Jugador> jugadores;

  String _nombre(String id) => jugadores[id]?.nombre ?? '—';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;

    // El notificador se toma antes de cerrar la hoja: al cerrarla este widget
    // deja de existir, pero la acción sigue y guarda.
    void anotar(String corredorId, {required bool exito}) {
      final CapturaAcciones acciones = ref.read(
        capturaAccionesProvider.notifier,
      );
      Navigator.of(context).pop();
      acciones.registrarRobo(vista.juego.id, corredorId, exito: exito);
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          tokens.space.s20,
          tokens.space.s20,
          tokens.space.s20,
          tokens.space.s16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: Text(l10n.roboTitulo, style: tokens.text.h1),
                    ),
                    SizedBox(height: tokens.space.s8),
                    Text(l10n.roboSubtitulo, style: tokens.text.bodySmall),
                    SizedBox(height: tokens.space.s4),
                    Text(l10n.roboAyuda, style: tokens.text.bodySmall),
                    SizedBox(height: tokens.space.s20),
                    for (final (UbicacionCorredor base, String id) corredor
                        in vista.corredoresQueRoban)
                      Padding(
                        padding: EdgeInsets.only(bottom: tokens.space.s16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text(
                              l10n.capturaCorredorEnBase(
                                _nombre(corredor.$2),
                                l10n.etiquetaBase(corredor.$1),
                              ),
                              style: tokens.text.bodyStrong,
                            ),
                            SizedBox(height: tokens.space.s8),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: LiqButton.primary(
                                    key: ValueKey<String>(
                                      'robo-ok-${corredor.$2}',
                                    ),
                                    label: l10n.botonRoboExito,
                                    semanticLabel: l10n.roboExitoSemantica(
                                      _nombre(corredor.$2),
                                    ),
                                    onPressed: () =>
                                        anotar(corredor.$2, exito: true),
                                  ),
                                ),
                                SizedBox(width: tokens.space.s8),
                                Expanded(
                                  child: LiqButton.secondary(
                                    key: ValueKey<String>(
                                      'robo-out-${corredor.$2}',
                                    ),
                                    label: l10n.botonRoboOut,
                                    semanticLabel: l10n.roboOutSemantica(
                                      _nombre(corredor.$2),
                                    ),
                                    onPressed: () =>
                                        anotar(corredor.$2, exito: false),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            LiqButton.secondary(
              label: l10n.botonCancelar,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
