import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/rutas.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../estadisticas/domain/estadisticas_resumen.dart';
import '../../estadisticas/domain/filtro_estadisticas.dart';
import '../../estadisticas/domain/formato_estadistico.dart';
import '../../estadisticas/domain/juego_con_turnos.dart';
import '../../estadisticas/domain/vista_estadisticas.dart';
import '../../estadisticas/presentation/estadisticas_providers.dart';
import '../../estadisticas/presentation/etiquetas_estadisticas.dart';
import 'etiquetas_equipo.dart';
import 'jugadores_providers.dart';

/// Cuántos juegos se dibujan como máximo en la tendencia de un jugador.
const int juegosEnTendencia = 10;

/// Perfil de un jugador: su AVG con el filtro de Stats, sus números, su
/// tendencia juego a juego y su rendimiento por modalidad.
class JugadorPerfilPantalla extends ConsumerWidget {
  const JugadorPerfilPantalla({super.key, required this.jugadorId});

  final String jugadorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;

    Widget noEncontrado() => Scaffold(
      body: SafeArea(
        child: LiqEmptyState(
          icon: Icons.person_off_outlined,
          title: l10n.errorJugadorNoEncontradoTitulo,
          message: l10n.errorJugadorNoEncontrado,
          action: LiqButton.secondary(
            label: l10n.botonVolver,
            expanded: false,
            onPressed: () => context.go(Rutas.equipo),
          ),
        ),
      ),
    );

    return switch (ref.watch(jugadoresProvider)) {
      AsyncData(value: final List<Jugador> lista) => switch (lista
          .where((Jugador j) => j.id == jugadorId)
          .firstOrNull) {
        final Jugador jugador => _Perfil(jugador: jugador),
        null => noEncontrado(),
      },
      AsyncError() => noEncontrado(),
      _ => const Scaffold(body: SizedBox.shrink()),
    };
  }
}

class _Perfil extends ConsumerWidget {
  const _Perfil({required this.jugador});

  final Jugador jugador;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final VistaEstadisticas? vista = ref.watch(vistaEstadisticasProvider).value;
    final List<JuegoConTurnos>? todos = ref
        .watch(juegosConTurnosProvider)
        .value;

    final String posicion = l10n.etiquetaPosicion(jugador.posicion);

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
                        titulo: jugador.nombre,
                        etiquetaVolver: l10n.botonVolver,
                        onVolver: () => context.pop(),
                      ),
                      SizedBox(height: tokens.space.s16),
                      Padding(
                        padding: EdgeInsets.only(left: tokens.space.s8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            MergeSemantics(
                              child: Row(
                                children: <Widget>[
                                  LiqAvatar(name: jugador.nombre, size: 64),
                                  SizedBox(width: tokens.space.s16),
                                  Expanded(
                                    child: Text(
                                      jugador.numero == null
                                          ? posicion
                                          : l10n.jugadorPosicionNumero(
                                              posicion,
                                              jugador.numero!,
                                            ),
                                      style: tokens.text.body,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (vista != null && todos != null) ...<Widget>[
                              SizedBox(height: tokens.space.s20),
                              _TarjetaAvg(jugador: jugador, vista: vista),
                              ..._numeros(context, vista.deJugador(jugador.id)),
                              SizedBox(height: tokens.space.s20),
                              _Tendencia(jugador: jugador, vista: vista),
                              SizedBox(height: tokens.space.s20),
                              _PorModalidad(
                                jugador: jugador,
                                todos: todos,
                                filtro: vista.filtro,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    tokens.space.s20,
                    tokens.space.s8,
                    tokens.space.s20,
                    tokens.space.s16,
                  ),
                  child: LiqButton.secondary(
                    key: const ValueKey<String>('editar-jugador'),
                    label: l10n.botonEditarJugador,
                    icon: Icons.edit_outlined,
                    onPressed: () =>
                        context.push(Rutas.jugadorEditar(jugador.id)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// AB, H, HR, RBI, BB y K en dos filas de tres tarjetas. Sin turnos no hay
  /// nada que contar y no se muestran.
  List<Widget> _numeros(BuildContext context, EstadisticasResumen r) {
    if (r.turnos == 0) return const <Widget>[];
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;

    Widget numero(String clave, String sigla, String nombre, int valor) =>
        LiqMetricCard(
          key: ValueKey<String>('numero-$clave'),
          label: sigla,
          value: '$valor',
          semanticLabel: l10n.perfilNumeroSemantica(nombre, '$valor'),
        );

    Widget fila(List<Widget> tres) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < tres.length; i++) ...<Widget>[
            if (i > 0) SizedBox(width: tokens.space.s8),
            Expanded(child: tres[i]),
          ],
        ],
      ),
    );

    return <Widget>[
      SizedBox(height: tokens.space.s20),
      Semantics(
        header: true,
        child: Text(
          l10n.perfilNumerosTitulo.toUpperCase(),
          style: tokens.text.caption,
        ),
      ),
      SizedBox(height: tokens.space.s8),
      fila(<Widget>[
        numero('ab', l10n.colAlBat, l10n.perfilNumeroAlBat, r.alBat),
        numero('h', l10n.colHits, l10n.perfilNumeroHits, r.hits),
        numero(
          'hr',
          l10n.resultadoCodigoHomerun,
          l10n.perfilNumeroJonrones,
          r.jonrones,
        ),
      ]),
      SizedBox(height: tokens.space.s8),
      fila(<Widget>[
        numero(
          'rbi',
          l10n.colImpulsadas,
          l10n.perfilNumeroImpulsadas,
          r.carrerasImpulsadas,
        ),
        numero(
          'bb',
          l10n.colBasesPorBolas,
          l10n.perfilNumeroBases,
          r.basesPorBolas,
        ),
        numero('k', l10n.colPonches, l10n.perfilNumeroPonches, r.ponches),
      ]),
      // Los robos solo se muestran si el jugador los intentó.
      if (r.robos + r.atrapadoRobando > 0) ...<Widget>[
        SizedBox(height: tokens.space.s8),
        fila(<Widget>[
          numero(
            'sb',
            l10n.resultadoCodigoRoboDeBase,
            l10n.perfilNumeroRobos,
            r.robos,
          ),
          numero(
            'cs',
            l10n.resultadoCodigoAtrapadoRobando,
            l10n.perfilNumeroAtrapados,
            r.atrapadoRobando,
          ),
        ]),
      ],
    ];
  }
}

/// El AVG del jugador con el filtro elegido y, si es el mejor, su insignia.
class _TarjetaAvg extends StatelessWidget {
  const _TarjetaAvg({required this.jugador, required this.vista});

  final Jugador jugador;
  final VistaEstadisticas vista;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final EstadisticasResumen r = vista.deJugador(jugador.id);
    final bool esLider = vista.liderId == jugador.id;
    final int juegos = vista.juegos
        .where(
          (JuegoConTurnos j) =>
              j.eventos.any((EventoTurno e) => e.jugadorId == jugador.id),
        )
        .length;

    return LiqCard(
      key: const ValueKey<String>('perfil-avg'),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.etiquetaAvgFiltro(vista.filtro).toUpperCase(),
              style: tokens.text.caption,
            ),
            SizedBox(height: tokens.space.s8),
            Wrap(
              spacing: tokens.space.s12,
              runSpacing: tokens.space.s8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  formatearPromedio(r.avg),
                  style: tokens.text.display.copyWith(
                    color: tokens.colors.accent,
                  ),
                ),
                if (esLider)
                  LiqStatusPill(
                    label: l10n.perfilMejorDelEquipo,
                    tone: LiqPillTone.accent,
                  ),
              ],
            ),
            SizedBox(height: tokens.space.s8),
            Text(
              r.alBat == 0
                  ? l10n.perfilSinTurnos
                  : l10n.statsBaseLinea(r.alBat, juegos),
              style: tokens.text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// AVG acumulado juego a juego. Con menos de dos juegos no hay tendencia.
class _Tendencia extends StatelessWidget {
  const _Tendencia({required this.jugador, required this.vista});

  final Jugador jugador;
  final VistaEstadisticas vista;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    List<PuntoTendencia> puntos = tendenciaDeJugador(vista.juegos, jugador.id);
    if (puntos.length > juegosEnTendencia) {
      puntos = puntos.sublist(puntos.length - juegosEnTendencia);
    }

    return LiqCard(
      key: const ValueKey<String>('perfil-tendencia'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(l10n.perfilTendenciaTitulo, style: tokens.text.h2),
          ),
          SizedBox(height: tokens.space.s4),
          Text(l10n.perfilTendenciaSubtitulo, style: tokens.text.bodySmall),
          SizedBox(height: tokens.space.s16),
          if (puntos.length < 2)
            Text(
              l10n.perfilTendenciaVacio,
              style: tokens.text.body.copyWith(color: tokens.colors.textMuted),
            )
          else
            LiqLineChart(
              values: <double>[for (final PuntoTendencia p in puntos) p.avg],
              xLabels: puntos.length <= 6
                  ? <String>[
                      for (final PuntoTendencia p in puntos)
                        etiquetaFechaCorta(context, p.fecha),
                    ]
                  : null,
              semanticLabel: l10n.perfilTendenciaSemantica(
                formatearPromedio(puntos.first.avg),
                formatearPromedio(puntos.last.avg),
                puntos.length,
              ),
            ),
        ],
      ),
    );
  }
}

/// AVG y OPS del jugador en Slowpitch frente a Fastpitch, con el alcance del
/// filtro (la modalidad elegida en Stats no aplica: aquí se comparan las dos).
class _PorModalidad extends StatelessWidget {
  const _PorModalidad({
    required this.jugador,
    required this.todos,
    required this.filtro,
  });

  final Jugador jugador;
  final List<JuegoConTurnos> todos;
  final FiltroStats filtro;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final Map<TipoJuego, EstadisticasResumen> resumenes = resumenPorModalidad(
      todos,
      filtro,
      jugador.id,
    );

    Widget fila(TipoJuego modalidad, {required bool ultima}) {
      final EstadisticasResumen r = resumenes[modalidad]!;
      final String nombre = l10n.etiquetaModalidad(modalidad);
      final String avg = formatearPromedio(r.avg);
      final String ops = formatearPromedio(r.ops);
      return Semantics(
        container: true,
        excludeSemantics: true,
        label: l10n.perfilModalidadSemantica(nombre, avg, ops, r.alBat),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: ultima
                ? null
                : Border(bottom: BorderSide(color: tokens.colors.border)),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: tokens.space.s12),
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: Text(nombre, style: tokens.text.bodyStrong),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    avg,
                    textAlign: TextAlign.end,
                    style: tokens.text.figureS,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    ops,
                    textAlign: TextAlign.end,
                    style: tokens.text.figureS,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return LiqCard(
      key: const ValueKey<String>('perfil-modalidades'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(l10n.perfilModalidadesTitulo, style: tokens.text.h2),
          ),
          SizedBox(height: tokens.space.s12),
          ExcludeSemantics(
            child: Row(
              children: <Widget>[
                const Expanded(flex: 3, child: SizedBox.shrink()),
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.statsAvg,
                    textAlign: TextAlign.end,
                    style: tokens.text.caption,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.statsOps,
                    textAlign: TextAlign.end,
                    style: tokens.text.caption,
                  ),
                ),
              ],
            ),
          ),
          fila(TipoJuego.slowpitch, ultima: false),
          fila(TipoJuego.fastpitch, ultima: true),
        ],
      ),
    );
  }
}
