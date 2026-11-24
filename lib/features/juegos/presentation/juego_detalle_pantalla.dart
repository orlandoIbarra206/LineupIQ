import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/rutas.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../equipo/presentation/etiquetas_equipo.dart';
import '../../equipo/presentation/jugadores_providers.dart';
import 'accion_captura_juego.dart';
import 'etiquetas_juego.dart';
import 'guardar_juego_view_model.dart';
import 'juegos_providers.dart';
import 'resumen_juego.dart';

/// Resumen de un juego. Si está programado, permite editarlo o cancelarlo.
class JuegoDetallePantalla extends ConsumerWidget {
  const JuegoDetallePantalla({super.key, required this.juegoId});

  final String juegoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<Juego?> juego = ref.watch(juegoPorIdProvider(juegoId));

    return switch (juego) {
      AsyncData(value: final Juego j?) => _Detalle(juego: j),
      AsyncData() || AsyncError() => Scaffold(
        body: SafeArea(
          child: LiqEmptyState(
            icon: Icons.sports_baseball_outlined,
            title: context.l10n.errorJuegoNoEncontradoTitulo,
            message: context.l10n.errorJuegoNoEncontrado,
            action: LiqButton.secondary(
              label: context.l10n.botonVolver,
              expanded: false,
              onPressed: () => context.pop(),
            ),
          ),
        ),
      ),
      _ => const Scaffold(body: SizedBox.shrink()),
    };
  }
}

class _Detalle extends ConsumerWidget {
  const _Detalle({required this.juego});

  final Juego juego;

  Future<void> _cancelar(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = context.l10n;
    final bool confirmado = await mostrarDialogoConfirmacion(
      context,
      titulo: l10n.confirmarCancelarJuegoTitulo(juego.rival),
      mensaje: l10n.confirmarCancelarJuegoMensaje,
      etiquetaConfirmar: l10n.botonConfirmarCancelarJuego,
      etiquetaCancelar: l10n.botonMantenerJuego,
      peligro: true,
    );
    if (!confirmado || !context.mounted) return;
    final bool ok = await ref
        .read(guardarJuegoProvider.notifier)
        .cancelar(juego.id);
    if (ok && context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final bool programado = juego.estado == EstadoJuego.programado;
    final bool enCurso = juego.estado == EstadoJuego.enCurso;
    final bool finalizado = juego.estado == EstadoJuego.finalizado;
    final GuardarJuegoEstado estado = ref.watch(guardarJuegoProvider);
    final bool enProceso = estado is GuardarJuegoEnProceso;
    final bool falloAlCancelar =
        estado is GuardarJuegoConError && estado.alCancelar;

    final Map<String, bool> asistencia =
        ref.watch(asistenciaDeJuegoProvider(juego.id)).value ??
        const <String, bool>{};
    final List<String> orden =
        ref.watch(ordenDeJuegoProvider(juego.id)).value ?? const <String>[];
    final Map<String, Jugador> jugadoresPorId = <String, Jugador>{
      for (final Jugador j
          in ref.watch(jugadoresProvider).value ?? const <Jugador>[])
        j.id: j,
    };

    final int presentes = asistencia.values.where((bool v) => v).length;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: <Widget>[
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      tokens.space.s12,
                      tokens.space.s12,
                      tokens.space.s20,
                      tokens.space.s16,
                    ),
                    children: <Widget>[
                      LiqEncabezadoAtras(
                        titulo: l10n.juegoContra(juego.rival),
                        etiquetaVolver: l10n.botonVolver,
                        onVolver: () => context.pop(),
                      ),
                      SizedBox(height: tokens.space.s16),
                      Padding(
                        padding: EdgeInsets.only(left: tokens.space.s8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Align(
                              alignment: Alignment.centerLeft,
                              child: LiqStatusPill(
                                label: l10n.etiquetaEstado(juego.estado),
                                tone: tonoDeEstado(juego.estado),
                              ),
                            ),
                            SizedBox(height: tokens.space.s16),
                            if (enCurso || finalizado) ...<Widget>[
                              ResumenJuego(juego: juego),
                              SizedBox(height: tokens.space.s24),
                            ],
                            LiqCard(
                              child: Column(
                                children: <Widget>[
                                  _Dato(
                                    l10n.campoFecha,
                                    formatearFecha(
                                      context,
                                      juego.fechaHora.toLocal(),
                                    ),
                                  ),
                                  _Dato(
                                    l10n.campoHora,
                                    formatearHora(
                                      context,
                                      juego.fechaHora.toLocal(),
                                    ),
                                  ),
                                  if (juego.lugar != null)
                                    _Dato(l10n.campoLugar, juego.lugar!),
                                  _Dato(
                                    l10n.campoModalidad,
                                    l10n.etiquetaModalidad(juego.tipoJuego),
                                  ),
                                  _Dato(
                                    l10n.campoCategoria,
                                    l10n.etiquetaCategoria(juego.categoria),
                                  ),
                                  _Dato(
                                    l10n.campoCondicion,
                                    l10n.etiquetaCondicion(
                                      somosLocales: juego.somosLocales,
                                    ),
                                  ),
                                  _Dato(
                                    l10n.campoEntradas,
                                    '${juego.entradasProgramadas}',
                                  ),
                                  _Dato(
                                    l10n.campoBateadores,
                                    '${juego.bateadoresEnOrden}',
                                    ultimo: true,
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: tokens.space.s24),
                            Text(
                              l10n.filaAsistencia.toUpperCase(),
                              style: tokens.text.caption,
                            ),
                            SizedBox(height: tokens.space.s8),
                            Text(
                              asistencia.isEmpty
                                  ? l10n.asistenciaSinJugadores
                                  : l10n.asistenciaResumen(
                                      presentes,
                                      asistencia.length,
                                    ),
                              style: tokens.text.body,
                            ),
                            SizedBox(height: tokens.space.s24),
                            Text(
                              l10n.filaOrdenAlBat.toUpperCase(),
                              style: tokens.text.caption,
                            ),
                            SizedBox(height: tokens.space.s8),
                            if (orden.isEmpty)
                              Text(
                                l10n.ordenResumen(0),
                                style: tokens.text.body.copyWith(
                                  color: tokens.colors.textMuted,
                                ),
                              )
                            else
                              for (int i = 0; i < orden.length; i++)
                                if (jugadoresPorId[orden[i]]
                                    case final Jugador j)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      bottom: tokens.space.s8,
                                    ),
                                    child: MergeSemantics(
                                      child: Row(
                                        children: <Widget>[
                                          SizedBox(
                                            width: 28,
                                            child: Text(
                                              '${i + 1}',
                                              style: tokens.text.figureS
                                                  .copyWith(
                                                    color: tokens.colors.accent,
                                                  ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              '${j.nombre} · '
                                              '${l10n.etiquetaPosicion(j.posicion)}',
                                              style: tokens.text.body,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (finalizado)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      tokens.space.s20,
                      tokens.space.s8,
                      tokens.space.s20,
                      tokens.space.s16,
                    ),
                    child: LiqButton.primary(
                      key: const ValueKey<String>('exportar-box-score'),
                      label: l10n.botonCompartirBoxScore,
                      icon: Icons.ios_share,
                      onPressed: () => context.push(Rutas.exportar(juego.id)),
                    ),
                  )
                else if (enCurso)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      tokens.space.s20,
                      tokens.space.s8,
                      tokens.space.s20,
                      tokens.space.s16,
                    ),
                    child: LiqButton.primary(
                      key: const ValueKey<String>('continuar-captura'),
                      label: l10n.botonContinuarCaptura,
                      icon: Icons.sports_baseball_outlined,
                      onPressed: () => abrirCaptura(context, ref, juego),
                    ),
                  )
                else if (programado)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      tokens.space.s20,
                      tokens.space.s8,
                      tokens.space.s20,
                      tokens.space.s16,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (falloAlCancelar) ...<Widget>[
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              l10n.errorCancelarJuego,
                              style: tokens.text.bodySmall.copyWith(
                                color: tokens.colors.dangerOnTint,
                              ),
                            ),
                          ),
                          SizedBox(height: tokens.space.s8),
                        ],
                        LiqButton.primary(
                          key: const ValueKey<String>('iniciar-juego'),
                          label: l10n.botonIniciarJuego,
                          icon: Icons.play_arrow_rounded,
                          onPressed: enProceso
                              ? null
                              : () => abrirCaptura(context, ref, juego),
                        ),
                        SizedBox(height: tokens.space.s12),
                        LiqButton.secondary(
                          key: const ValueKey<String>('editar-juego'),
                          label: l10n.botonEditarJuego,
                          icon: Icons.edit_outlined,
                          onPressed: enProceso
                              ? null
                              : () => context.push(Rutas.juegoEditar(juego.id)),
                        ),
                        SizedBox(height: tokens.space.s12),
                        LiqButton.danger(
                          key: const ValueKey<String>('cancelar-juego'),
                          label: l10n.botonCancelarJuego,
                          onPressed: enProceso
                              ? null
                              : () => _cancelar(context, ref),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Una fila etiqueta/valor del resumen.
class _Dato extends StatelessWidget {
  const _Dato(this.etiqueta, this.valor, {this.ultimo = false});

  final String etiqueta;
  final String valor;
  final bool ultimo;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    return MergeSemantics(
      child: Padding(
        padding: EdgeInsets.only(bottom: ultimo ? 0 : tokens.space.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              flex: 4,
              child: Text(etiqueta, style: tokens.text.bodySmall),
            ),
            Expanded(
              flex: 5,
              child: Text(
                valor,
                style: tokens.text.body,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
