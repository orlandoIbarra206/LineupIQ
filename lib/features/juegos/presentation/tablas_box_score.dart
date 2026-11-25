import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../domain/box_score.dart';

const double _celdaEntrada = 28;
const double _etiquetaMarcador = 72;
const double _celdaBox = 36;
const double _etiquetaBox = 96;

/// Ancho de la columna de nombres en la imagen que se comparte: más ancha que
/// en la pantalla para que casi ningún nombre se parta en dos líneas.
const double etiquetaMarcadorExportada = 112;
const double etiquetaBoxExportada = 132;

/// Ancho mínimo que necesitan las dos tablas para mostrarse completas sin
/// desplazarse (a tamaño de texto normal). Sirve para dimensionar la tarjeta
/// que se exporta como imagen. Los anchos de las columnas de nombres se pueden
/// cambiar ([etiquetaMarcador] y [etiquetaBox]).
double anchoMinimoTablas(
  DatosBoxScore datos, {
  double etiquetaMarcador = _etiquetaMarcador,
  double etiquetaBox = _etiquetaBox,
}) => math.max(
  etiquetaMarcador + (datos.entradas + 1) * _celdaEntrada,
  etiquetaBox + 6 * _celdaBox,
);

/// Nota al pie del box score con quién fue golpeado (HBP) y quién conectó un
/// elevado de sacrificio (SF): ninguno de los dos es turno al bat, así que la
/// tabla por sí sola no los muestra. Vacía si no hubo ninguno.
String notaBoxScore(AppLocalizations l10n, DatosBoxScore datos) {
  String nombres(List<VecesDeJugador> lista) => lista
      .map(
        (VecesDeJugador v) =>
            v.veces > 1 ? '${v.nombre} (${v.veces})' : v.nombre,
      )
      .join(', ');

  return <String>[
    if (datos.golpeados.isNotEmpty)
      l10n.boxScoreNotaGolpeados(nombres(datos.golpeados)),
    if (datos.elevadosSacrificio.isNotEmpty)
      l10n.boxScoreNotaSacrificios(nombres(datos.elevadosSacrificio)),
    if (datos.robos.isNotEmpty) l10n.boxScoreNotaRobos(nombres(datos.robos)),
    if (datos.atrapadosRobando.isNotEmpty)
      l10n.boxScoreNotaAtrapados(nombres(datos.atrapadosRobando)),
  ].join(' · ');
}

/// Factor por el que el usuario agranda el texto (1 = tamaño normal).
double _escalaTexto(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(14) / 14;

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
/// Con [desplazable] en `false` nunca se desplaza: quien la usa garantiza el
/// ancho (ver [anchoMinimoTablas]).
class _TablaAjustable extends StatelessWidget {
  const _TablaAjustable({
    required this.columnas,
    required this.anchoCelda,
    required this.anchoEtiquetaMinimo,
    required this.desplazable,
    required this.constructor,
  });

  final int columnas;
  final double anchoCelda;
  final double anchoEtiquetaMinimo;
  final bool desplazable;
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
          final Widget contenido = constructor(anchoEtiqueta);
          if (!desplazable) return contenido;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: anchoEtiqueta + columnas * anchoCelda,
              child: contenido,
            ),
          );
        },
      ),
    );
  }
}

/// Carreras de cada equipo por entrada. El equipo visitante va arriba.
class TablaMarcadorPorEntrada extends StatelessWidget {
  const TablaMarcadorPorEntrada({
    super.key,
    required this.datos,
    this.desplazable = true,
    this.etiquetaMinima = _etiquetaMarcador,
  });

  final DatosBoxScore datos;
  final bool desplazable;

  /// Ancho mínimo de la columna de nombres.
  final double etiquetaMinima;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final double k = _escalaTexto(context);
    final int entradas = datos.entradas;
    final int ultima = datos.ultimaEntrada;

    String nombre(LineaEntradas f) => f.nombre.isEmpty ? '—' : f.nombre;
    String celda(LineaEntradas f, int entrada) =>
        entrada > ultima ? '–' : '${f.porEntrada[entrada] ?? 0}';

    String descripcion(LineaEntradas f) {
      final String entradasTexto = <String>[
        for (int e = 1; e <= entradas; e++)
          e > ultima
              ? l10n.marcadorEntradaSinJugar(e)
              : l10n.marcadorEntradaSemantica(f.porEntrada[e] ?? 0, e),
      ].join(', ');
      return l10n.marcadorFilaSemantica(nombre(f), entradasTexto, f.total);
    }

    final double anchoCelda = _celdaEntrada * k;

    return _TablaAjustable(
      columnas: entradas + 1,
      anchoCelda: anchoCelda,
      anchoEtiquetaMinimo: etiquetaMinima * math.min(k, 1.5),
      desplazable: desplazable,
      constructor: (double anchoEtiqueta) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ExcludeSemantics(
            child: _FilaTabla(
              etiqueta: '',
              anchoEtiqueta: anchoEtiqueta,
              anchoCelda: anchoCelda,
              estiloCelda: tokens.text.caption,
              celdas: <String>[
                for (int e = 1; e <= entradas; e++) '$e',
                l10n.colTotal,
              ],
            ),
          ),
          for (int i = 0; i < datos.lineas.length; i++)
            Semantics(
              container: true,
              excludeSemantics: true,
              label: descripcion(datos.lineas[i]),
              child: _FilaTabla(
                etiqueta: nombre(datos.lineas[i]),
                anchoEtiqueta: anchoEtiqueta,
                anchoCelda: anchoCelda,
                estiloEtiqueta: tokens.text.bodyStrong,
                divisor: i < datos.lineas.length - 1,
                celdas: <String>[
                  for (int e = 1; e <= entradas; e++) celda(datos.lineas[i], e),
                  '${datos.lineas[i].total}',
                ],
                estiloCelda: tokens.text.body,
              ),
            ),
        ],
      ),
    );
  }
}

/// AB, H, R, RBI, BB y K de cada bateador, en el orden al bat, y los totales.
class TablaBoxScore extends StatelessWidget {
  const TablaBoxScore({
    super.key,
    required this.datos,
    this.desplazable = true,
    this.etiquetaMinima = _etiquetaBox,
  });

  final DatosBoxScore datos;
  final bool desplazable;

  /// Ancho mínimo de la columna de nombres.
  final double etiquetaMinima;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final double k = _escalaTexto(context);

    List<String> celdas(LineaBateador l) => <String>[
      '${l.alBat}',
      '${l.hits}',
      '${l.carreras}',
      '${l.impulsadas}',
      '${l.basesPorBolas}',
      '${l.ponches}',
    ];

    String descripcion(LineaBateador l, String nombre) =>
        l10n.boxScoreFilaSemantica(
          nombre,
          l.alBat,
          l.hits,
          l.carreras,
          l.impulsadas,
          l.basesPorBolas,
          l.ponches,
        );

    final double anchoCelda = _celdaBox * k;
    final LineaBateador totales = datos.totales;
    final String nota = notaBoxScore(l10n, datos);

    final Widget tabla = _TablaAjustable(
      columnas: 6,
      anchoCelda: anchoCelda,
      anchoEtiquetaMinimo: etiquetaMinima * math.min(k, 1.5),
      desplazable: desplazable,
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
          for (final LineaBateador l in datos.bateadores)
            Semantics(
              container: true,
              excludeSemantics: true,
              label: descripcion(l, l.nombre),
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
            label: descripcion(totales, l10n.filaTotales),
            child: _FilaTabla(
              etiqueta: l10n.filaTotales,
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

    if (nota.isEmpty) return tabla;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        tabla,
        Padding(
          padding: EdgeInsets.only(top: tokens.space.s8),
          child: Text(nota, style: tokens.text.bodySmall),
        ),
      ],
    );
  }
}
