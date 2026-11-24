import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../captura/domain/marcador.dart';
import '../../captura/presentation/captura_providers.dart';
import '../../estadisticas/domain/estadisticas_resumen.dart';
import 'etiquetas_juego.dart';
import 'juegos_providers.dart';

/// Marcador de un juego en curso o finalizado. En un juego finalizado añade el
/// marcador por entrada y el box score de cada bateador.
class ResumenJuego extends ConsumerWidget {
  const ResumenJuego({super.key, required this.juego});

  final Juego juego;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;

    final List<EventoTurno>? eventos = ref
        .watch(eventosDeJuegoProvider(juego.id))
        .value;
    final List<CarreraRival>? rival = ref
        .watch(carrerasRivalProvider(juego.id))
        .value;
    if (eventos == null || rival == null) return const SizedBox.shrink();

    final List<String> orden =
        ref.watch(ordenDeJuegoProvider(juego.id)).value ?? const <String>[];
    final Map<String, Jugador> jugadores = <String, Jugador>{
      for (final Jugador j
          in ref.watch(jugadoresConBajasProvider).value ?? const <Jugador>[])
        j.id: j,
    };
    final String nombreEquipo =
        ref.watch(equipoActivoProvider).value?.nombre ?? '';
    final Marcador marcador = Marcador.de(eventos, rival);
    final bool finalizado = juego.estado == EstadoJuego.finalizado;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _TarjetaMarcador(
          nombreEquipo: nombreEquipo,
          nombreRival: juego.rival,
          marcador: marcador,
          finalizado: finalizado,
        ),
        if (finalizado) ...<Widget>[
          SizedBox(height: tokens.space.s24),
          _Titulo(l10n.marcadorPorEntradaTitulo),
          SizedBox(height: tokens.space.s8),
          _MarcadorPorEntrada(
            juego: juego,
            nombreEquipo: nombreEquipo,
            marcador: marcador,
            ultimaEntrada: _ultimaEntrada(eventos, rival),
          ),
          SizedBox(height: tokens.space.s24),
          _Titulo(l10n.boxScoreTitulo),
          SizedBox(height: tokens.space.s8),
          if (eventos.isEmpty)
            Text(
              l10n.boxScoreVacio,
              style: tokens.text.body.copyWith(color: tokens.colors.textMuted),
            )
          else
            _BoxScore(eventos: eventos, orden: orden, jugadores: jugadores),
        ] else ...<Widget>[
          SizedBox(height: tokens.space.s16),
          Text(l10n.detalleEnCursoNota, style: tokens.text.bodySmall),
        ],
      ],
    );
  }
}

/// Última entrada en la que hay algo anotado (turnos o carreras del rival).
int _ultimaEntrada(List<EventoTurno> eventos, List<CarreraRival> rival) {
  int ultima = 0;
  for (final EventoTurno e in eventos) {
    ultima = math.max(ultima, e.entrada);
  }
  for (final CarreraRival c in rival) {
    if (c.carreras > 0) ultima = math.max(ultima, c.entrada);
  }
  return ultima;
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(texto.toUpperCase(), style: context.liq.text.caption),
    );
  }
}

/// Factor por el que el usuario agranda el texto (1 = tamaño normal).
double _escalaTexto(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(14) / 14;

/// Los dos equipos con sus carreras y, en un juego finalizado, el resultado.
class _TarjetaMarcador extends StatelessWidget {
  const _TarjetaMarcador({
    required this.nombreEquipo,
    required this.nombreRival,
    required this.marcador,
    required this.finalizado,
  });

  final String nombreEquipo;
  final String nombreRival;
  final Marcador marcador;
  final bool finalizado;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final String equipo = nombreEquipo.isEmpty ? '—' : nombreEquipo;
    final String resultado = l10n.etiquetaResultado(
      marcador.nosotros,
      marcador.rival,
    );
    final String descripcion = l10n.capturaMarcadorSemantica(
      equipo,
      marcador.nosotros,
      nombreRival,
      marcador.rival,
    );

    return LiqCard(
      child: Semantics(
        container: true,
        excludeSemantics: true,
        label: finalizado ? '$resultado. $descripcion' : descripcion,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        equipo.toUpperCase(),
                        style: tokens.text.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: tokens.space.s4),
                      Text('${marcador.nosotros}', style: tokens.text.display),
                    ],
                  ),
                ),
                SizedBox(width: tokens.space.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        nombreRival.toUpperCase(),
                        style: tokens.text.caption,
                        textAlign: TextAlign.end,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: tokens.space.s4),
                      Text('${marcador.rival}', style: tokens.text.display),
                    ],
                  ),
                ),
              ],
            ),
            if (finalizado) ...<Widget>[
              SizedBox(height: tokens.space.s12),
              Align(
                alignment: Alignment.centerLeft,
                child: LiqStatusPill(
                  label: resultado,
                  tone: tonoDeResultado(marcador.nosotros, marcador.rival),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Una fila etiqueta + celdas de ancho fijo, con una línea divisoria.
class _FilaTabla extends StatelessWidget {
  const _FilaTabla({
    required this.etiqueta,
    required this.anchoEtiqueta,
    required this.celdas,
    required this.anchoCelda,
    this.estiloEtiqueta,
    this.estiloCelda,
    this.divisor = true,
  });

  final String etiqueta;
  final double anchoEtiqueta;
  final List<String> celdas;
  final double anchoCelda;
  final TextStyle? estiloEtiqueta;
  final TextStyle? estiloCelda;
  final bool divisor;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: divisor
            ? Border(bottom: BorderSide(color: tokens.colors.border))
            : null,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: tokens.space.s8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            SizedBox(
              width: anchoEtiqueta,
              child: Padding(
                padding: EdgeInsets.only(right: tokens.space.s8),
                child: Text(
                  etiqueta,
                  style: estiloEtiqueta ?? tokens.text.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            for (final String celda in celdas)
              SizedBox(
                width: anchoCelda,
                child: Text(
                  celda,
                  textAlign: TextAlign.center,
                  style: estiloCelda ?? tokens.text.body,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Ajusta una tabla al ancho disponible: la etiqueta ocupa lo que sobra y, si
/// no cabe (muchas entradas, texto muy grande), la tabla se desplaza.
class _TablaAjustable extends StatelessWidget {
  const _TablaAjustable({
    required this.columnas,
    required this.anchoCelda,
    required this.anchoEtiquetaMinimo,
    required this.constructor,
  });

  final int columnas;
  final double anchoCelda;
  final double anchoEtiquetaMinimo;
  final Widget Function(double anchoEtiqueta) constructor;

  @override
  Widget build(BuildContext context) {
    return LiqCard(
      padding: EdgeInsets.symmetric(
        horizontal: context.liq.space.s12,
        vertical: context.liq.space.s4,
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          final double anchoEtiqueta = math.max(
            anchoEtiquetaMinimo,
            c.maxWidth - columnas * anchoCelda,
          );
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: anchoEtiqueta + columnas * anchoCelda,
              child: constructor(anchoEtiqueta),
            ),
          );
        },
      ),
    );
  }
}

/// Carreras de cada equipo por entrada. El equipo visitante va arriba.
class _MarcadorPorEntrada extends StatelessWidget {
  const _MarcadorPorEntrada({
    required this.juego,
    required this.nombreEquipo,
    required this.marcador,
    required this.ultimaEntrada,
  });

  final Juego juego;
  final String nombreEquipo;
  final Marcador marcador;
  final int ultimaEntrada;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final double k = _escalaTexto(context);
    final int entradas = math.max(juego.entradasProgramadas, ultimaEntrada);
    final String equipo = nombreEquipo.isEmpty ? '—' : nombreEquipo;

    final ({String nombre, Map<int, int> porEntrada, int total}) nosotros = (
      nombre: equipo,
      porEntrada: marcador.nosotrosPorEntrada,
      total: marcador.nosotros,
    );
    final ({String nombre, Map<int, int> porEntrada, int total}) rival = (
      nombre: juego.rival,
      porEntrada: marcador.rivalPorEntrada,
      total: marcador.rival,
    );
    final List<({String nombre, Map<int, int> porEntrada, int total})> filas =
        juego.somosLocales
        ? <({String nombre, Map<int, int> porEntrada, int total})>[
            rival,
            nosotros,
          ]
        : <({String nombre, Map<int, int> porEntrada, int total})>[
            nosotros,
            rival,
          ];

    String celda(Map<int, int> porEntrada, int entrada) =>
        entrada > ultimaEntrada ? '–' : '${porEntrada[entrada] ?? 0}';

    String descripcion(
      ({String nombre, Map<int, int> porEntrada, int total}) f,
    ) {
      final String entradasTexto = <String>[
        for (int e = 1; e <= entradas; e++)
          e > ultimaEntrada
              ? l10n.marcadorEntradaSinJugar(e)
              : l10n.marcadorEntradaSemantica(f.porEntrada[e] ?? 0, e),
      ].join(', ');
      return l10n.marcadorFilaSemantica(f.nombre, entradasTexto, f.total);
    }

    final TextStyle encabezado = tokens.text.caption;

    return _TablaAjustable(
      columnas: entradas + 1,
      anchoCelda: 28 * k,
      anchoEtiquetaMinimo: 72 * math.min(k, 1.5),
      constructor: (double anchoEtiqueta) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ExcludeSemantics(
            child: _FilaTabla(
              etiqueta: '',
              anchoEtiqueta: anchoEtiqueta,
              anchoCelda: 28 * k,
              estiloCelda: encabezado,
              celdas: <String>[
                for (int e = 1; e <= entradas; e++) '$e',
                l10n.colTotal,
              ],
            ),
          ),
          for (int i = 0; i < filas.length; i++)
            Semantics(
              container: true,
              excludeSemantics: true,
              label: descripcion(filas[i]),
              child: _FilaTabla(
                etiqueta: filas[i].nombre,
                anchoEtiqueta: anchoEtiqueta,
                anchoCelda: 28 * k,
                estiloEtiqueta: tokens.text.bodyStrong,
                divisor: i < filas.length - 1,
                celdas: <String>[
                  for (int e = 1; e <= entradas; e++)
                    celda(filas[i].porEntrada, e),
                  '${filas[i].total}',
                ],
                estiloCelda: tokens.text.body,
              ),
            ),
        ],
      ),
    );
  }
}

/// Línea de un bateador en el box score.
typedef _LineaBox = ({
  String nombre,
  int alBat,
  int hits,
  int carreras,
  int impulsadas,
  int basesPorBolas,
  int ponches,
});

/// AB, H, R, RBI, BB y K de cada bateador, en el orden al bat, y los totales.
class _BoxScore extends StatelessWidget {
  const _BoxScore({
    required this.eventos,
    required this.orden,
    required this.jugadores,
  });

  final List<EventoTurno> eventos;
  final List<String> orden;
  final Map<String, Jugador> jugadores;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final double k = _escalaTexto(context);
    const CalculadoraEstadisticas calculadora = CalculadoraEstadisticas();

    final Map<String, EstadisticasResumen> stats = calculadora.porJugador(
      eventos,
    );
    final Map<String, int> carreras = calculadora.carrerasAnotadasPorJugador(
      eventos,
    );

    // Primero el orden al bat; después quien tenga turnos y no esté en él.
    final List<String> ids = <String>[
      ...orden,
      for (final String id in stats.keys)
        if (!orden.contains(id)) id,
    ];

    final List<_LineaBox> lineas = <_LineaBox>[
      for (final String id in ids)
        (
          nombre: jugadores[id]?.nombre ?? '—',
          alBat: stats[id]?.alBat ?? 0,
          hits: stats[id]?.hits ?? 0,
          carreras: carreras[id] ?? 0,
          impulsadas: stats[id]?.carrerasImpulsadas ?? 0,
          basesPorBolas: stats[id]?.basesPorBolas ?? 0,
          ponches: stats[id]?.ponches ?? 0,
        ),
    ];
    final _LineaBox totales = (
      nombre: l10n.filaTotales,
      alBat: lineas.fold(0, (int a, _LineaBox l) => a + l.alBat),
      hits: lineas.fold(0, (int a, _LineaBox l) => a + l.hits),
      carreras: lineas.fold(0, (int a, _LineaBox l) => a + l.carreras),
      impulsadas: lineas.fold(0, (int a, _LineaBox l) => a + l.impulsadas),
      basesPorBolas: lineas.fold(
        0,
        (int a, _LineaBox l) => a + l.basesPorBolas,
      ),
      ponches: lineas.fold(0, (int a, _LineaBox l) => a + l.ponches),
    );

    List<String> celdas(_LineaBox l) => <String>[
      '${l.alBat}',
      '${l.hits}',
      '${l.carreras}',
      '${l.impulsadas}',
      '${l.basesPorBolas}',
      '${l.ponches}',
    ];

    String descripcion(_LineaBox l) => l10n.boxScoreFilaSemantica(
      l.nombre,
      l.alBat,
      l.hits,
      l.carreras,
      l.impulsadas,
      l.basesPorBolas,
      l.ponches,
    );

    final double anchoCelda = 36 * k;

    return _TablaAjustable(
      columnas: 6,
      anchoCelda: anchoCelda,
      anchoEtiquetaMinimo: 96 * math.min(k, 1.5),
      constructor: (double anchoEtiqueta) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ExcludeSemantics(
            child: _FilaTabla(
              etiqueta: l10n.colBateador.toUpperCase(),
              anchoEtiqueta: anchoEtiqueta,
              anchoCelda: anchoCelda,
              estiloEtiqueta: tokens.text.caption,
              estiloCelda: tokens.text.caption,
              celdas: <String>[
                l10n.colAlBat,
                l10n.colHits,
                l10n.colCarreras,
                l10n.colImpulsadas,
                l10n.colBasesPorBolas,
                l10n.colPonches,
              ],
            ),
          ),
          for (final _LineaBox l in lineas)
            Semantics(
              container: true,
              excludeSemantics: true,
              label: descripcion(l),
              child: _FilaTabla(
                etiqueta: l.nombre,
                anchoEtiqueta: anchoEtiqueta,
                anchoCelda: anchoCelda,
                estiloEtiqueta: tokens.text.bodyStrong,
                celdas: celdas(l),
              ),
            ),
          Semantics(
            container: true,
            excludeSemantics: true,
            label: descripcion(totales),
            child: _FilaTabla(
              etiqueta: totales.nombre,
              anchoEtiqueta: anchoEtiqueta,
              anchoCelda: anchoCelda,
              estiloEtiqueta: tokens.text.bodyStrong.copyWith(
                color: tokens.colors.accent,
              ),
              estiloCelda: tokens.text.bodyStrong.copyWith(
                color: tokens.colors.accent,
              ),
              divisor: false,
              celdas: celdas(totales),
            ),
          ),
        ],
      ),
    );
  }
}
