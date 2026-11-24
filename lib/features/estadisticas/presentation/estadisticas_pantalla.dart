import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/rutas.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../domain/estadisticas_resumen.dart';
import '../domain/filtro_estadisticas.dart';
import '../domain/formato_estadistico.dart';
import '../domain/juego_con_turnos.dart';
import '../domain/vista_estadisticas.dart';
import 'estadisticas_providers.dart';
import 'etiquetas_estadisticas.dart';

/// Pestaña Stats: AVG, OBP, SLG y OPS del equipo y su AVG por semana, con los
/// filtros de juegos (Temporada, Últimos 5, Amistosos) y de modalidad.
class EstadisticasPantalla extends ConsumerWidget {
  const EstadisticasPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<VistaEstadisticas> vista = ref.watch(
      vistaEstadisticasProvider,
    );
    final bool hayTurnosEnAlgunJuego =
        ref.watch(juegosConTurnosProvider).value?.isNotEmpty ?? false;

    return LiqPagina(
      titulo: l10n.tituloStats,
      child: switch (vista) {
        AsyncData(value: final VistaEstadisticas v) => _Contenido(
          vista: v,
          hayTurnosEnAlgunJuego: hayTurnosEnAlgunJuego,
        ),
        AsyncError() => LiqEmptyState(
          icon: Icons.error_outline,
          title: l10n.errorAbrirDatosTitulo,
          message: l10n.errorAbrirDatosMensaje,
          action: LiqButton.secondary(
            label: l10n.botonReintentar,
            expanded: false,
            onPressed: () => ref.invalidate(juegosConTurnosProvider),
          ),
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _Contenido extends ConsumerWidget {
  const _Contenido({required this.vista, required this.hayTurnosEnAlgunJuego});

  final VistaEstadisticas vista;
  final bool hayTurnosEnAlgunJuego;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final FiltroStatsNotifier filtro = ref.read(filtroStatsProvider.notifier);
    final JuegoConTurnos? ultimoTerminado = ref
        .watch(juegosConTurnosProvider)
        .value
        ?.where((JuegoConTurnos j) => j.finalizado)
        .lastOrNull;

    // Sin ningún turno en toda la app no hay nada que filtrar: se explica cómo
    // llegar a las estadísticas en vez de ofrecer controles vacíos.
    if (!hayTurnosEnAlgunJuego) {
      return LiqEmptyState(
        icon: Icons.bar_chart_outlined,
        title: l10n.statsVacioTitulo,
        message: l10n.statsVacioMensaje,
      );
    }

    final List<TipoJuego?> modalidades = <TipoJuego?>[
      null,
      TipoJuego.fastpitch,
      TipoJuego.slowpitch,
    ];
    final bool mostrarModalidad =
        vista.variasModalidades || vista.filtro.modalidad != null;

    return ListView(
      padding: EdgeInsets.only(bottom: tokens.space.s24),
      children: <Widget>[
        Semantics(
          container: true,
          label: l10n.statsFiltroSemantica,
          child: LiqSegmentedControl(
            options: <String>[
              for (final AlcanceStats a in AlcanceStats.values)
                l10n.etiquetaAlcance(a),
            ],
            selectedIndex: AlcanceStats.values.indexOf(vista.filtro.alcance),
            onChanged: (int i) => filtro.elegirAlcance(AlcanceStats.values[i]),
          ),
        ),
        if (mostrarModalidad) ...<Widget>[
          SizedBox(height: tokens.space.s12),
          Semantics(
            container: true,
            label: l10n.statsModalidadSemantica,
            child: LiqSegmentedControl(
              options: <String>[
                l10n.statsModalidadTodas,
                l10n.modalidadFastpitch,
                l10n.modalidadSlowpitch,
              ],
              selectedIndex: modalidades.indexOf(vista.filtro.modalidad),
              onChanged: (int i) => filtro.elegirModalidad(modalidades[i]),
            ),
          ),
        ],
        SizedBox(height: tokens.space.s20),
        if (vista.sinDatos)
          Padding(
            padding: EdgeInsets.only(top: tokens.space.s24),
            child: LiqEmptyState(
              icon: Icons.bar_chart_outlined,
              title: l10n.statsSinDatosFiltroTitulo,
              message: l10n.statsSinDatosFiltroMensaje,
            ),
          )
        else ...<Widget>[
          _Metricas(equipo: vista.equipo),
          SizedBox(height: tokens.space.s8),
          Text(
            l10n.statsBaseLinea(vista.equipo.alBat, vista.juegos.length),
            style: tokens.text.bodySmall,
          ),
          SizedBox(height: tokens.space.s20),
          _AvgPorSemana(vista: vista),
        ],
        // El último juego terminado, sin importar el filtro: compartir un
        // box score no depende de qué estadísticas se estén viendo.
        if (ultimoTerminado != null) ...<Widget>[
          SizedBox(height: tokens.space.s20),
          _FilaExportar(juego: ultimoTerminado.juego),
        ],
      ],
    );
  }
}

/// "Exportar box score →": lleva a compartir el box score del último juego
/// terminado.
class _FilaExportar extends StatelessWidget {
  const _FilaExportar({required this.juego});

  final Juego juego;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final String subtitulo = l10n.statsExportarSubtitulo(juego.rival);

    return LiqCard(
      key: const ValueKey<String>('stats-exportar'),
      onTap: () => context.push(Rutas.exportar(juego.id)),
      semanticLabel: '${l10n.statsExportarFila}. $subtitulo',
      child: ExcludeSemantics(
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.statsExportarFila, style: tokens.text.bodyStrong),
                  SizedBox(height: tokens.space.s4),
                  Text(
                    subtitulo,
                    style: tokens.text.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            SizedBox(width: tokens.space.s12),
            Icon(Icons.chevron_right, color: tokens.colors.textMuted),
          ],
        ),
      ),
    );
  }
}

/// AVG, OBP, SLG y OPS en dos filas de dos tarjetas.
class _Metricas extends StatelessWidget {
  const _Metricas({required this.equipo});

  final EstadisticasResumen equipo;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;

    Widget fila(Widget a, Widget b) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(child: a),
          SizedBox(width: tokens.space.s12),
          Expanded(child: b),
        ],
      ),
    );

    return Column(
      children: <Widget>[
        fila(
          LiqMetricCard(
            key: const ValueKey<String>('metrica-avg'),
            label: l10n.statsAvg,
            value: formatearPromedio(equipo.avg),
            semanticLabel:
                '${l10n.statsAvgNombre} ${formatearPromedio(equipo.avg)}',
          ),
          LiqMetricCard(
            key: const ValueKey<String>('metrica-obp'),
            label: l10n.statsObp,
            value: formatearPromedio(equipo.obp),
            semanticLabel:
                '${l10n.statsObpNombre} ${formatearPromedio(equipo.obp)}',
          ),
        ),
        SizedBox(height: tokens.space.s12),
        fila(
          LiqMetricCard(
            key: const ValueKey<String>('metrica-slg'),
            label: l10n.statsSlg,
            value: formatearPromedio(equipo.slg),
            semanticLabel:
                '${l10n.statsSlgNombre} ${formatearPromedio(equipo.slg)}',
          ),
          LiqMetricCard(
            key: const ValueKey<String>('metrica-ops'),
            label: l10n.statsOps,
            value: formatearPromedio(equipo.ops),
            semanticLabel:
                '${l10n.statsOpsNombre} ${formatearPromedio(equipo.ops)}',
            emphasis: LiqMetricEmphasis.tinted,
          ),
        ),
      ],
    );
  }
}

/// Gráfica del AVG por semana y su cambio frente a la semana anterior. Con
/// menos de dos semanas no hay tendencia que dibujar y se explica por qué.
class _AvgPorSemana extends StatelessWidget {
  const _AvgPorSemana({required this.vista});

  final VistaEstadisticas vista;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final List<PuntoSemanal> serie = vista.serieSemanal;
    final double? cambio = vista.cambioSemanal;

    String textoCambio(double c) =>
        formatearCambio(c) == '.000' ? l10n.statsSinCambio : formatearCambio(c);
    LiqPillTone tono(double c) {
      if (formatearCambio(c) == '.000') return LiqPillTone.neutral;
      return c > 0 ? LiqPillTone.success : LiqPillTone.danger;
    }

    return LiqCard(
      key: const ValueKey<String>('avg-por-semana'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: tokens.space.s12,
            runSpacing: tokens.space.s8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(l10n.statsAvgSemanaTitulo, style: tokens.text.h2),
              ),
              if (cambio != null)
                Semantics(
                  container: true,
                  excludeSemantics: true,
                  label: l10n.statsCambioSemantica(textoCambio(cambio)),
                  child: LiqStatusPill(
                    label: textoCambio(cambio),
                    tone: tono(cambio),
                  ),
                ),
            ],
          ),
          SizedBox(height: tokens.space.s16),
          if (serie.length < 2)
            Text(
              l10n.statsAvgSemanaVacio,
              style: tokens.text.body.copyWith(color: tokens.colors.textMuted),
            )
          else
            LiqLineChart(
              values: <double>[for (final PuntoSemanal p in serie) p.avg],
              // Con muchas semanas las etiquetas se amontonan: se omiten.
              xLabels: serie.length <= 6
                  ? <String>[
                      for (final PuntoSemanal p in serie)
                        etiquetaFechaCorta(context, p.inicioSemana),
                    ]
                  : null,
              semanticLabel: l10n.statsAvgSemanaSemantica(
                formatearPromedio(serie.first.avg),
                formatearPromedio(serie.last.avg),
                serie.length,
              ),
            ),
        ],
      ),
    );
  }
}
