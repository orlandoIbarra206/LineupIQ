import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../equipo/presentation/etiquetas_equipo.dart';
import '../../juegos/domain/box_score.dart';
import '../../juegos/presentation/etiquetas_juego.dart';
import '../../juegos/presentation/tablas_box_score.dart';
import '../domain/textos_box_score.dart';

/// Arma los textos del PDF y de la imagen con las cadenas localizadas y la
/// fecha en la zona horaria del teléfono.
TextosBoxScore textosBoxScore(BuildContext context, DatosBoxScore datos) {
  final AppLocalizations l10n = context.l10n;
  final DateTime fecha = datos.juego.fechaHora.toLocal();
  final String equipo = datos.nombreEquipo.isEmpty ? '—' : datos.nombreEquipo;

  return TextosBoxScore(
    titulo: '$equipo ${datos.nosotros} – ${datos.rival} ${datos.juego.rival}',
    detalle: <String>[
      formatearFecha(context, fecha),
      formatearHora(context, fecha),
      if (datos.juego.lugar != null) datos.juego.lugar!,
      l10n.etiquetaCategoria(datos.juego.categoria),
      l10n.etiquetaModalidad(datos.juego.tipoJuego),
    ].join(' · '),
    resultado: l10n.etiquetaResultado(datos.nosotros, datos.rival),
    marcadorPorEntrada: l10n.marcadorPorEntradaTitulo,
    boxScore: l10n.boxScoreTitulo,
    bateador: l10n.colBateador,
    alBat: l10n.colAlBat,
    hits: l10n.colHits,
    carreras: l10n.colCarreras,
    impulsadas: l10n.colImpulsadas,
    basesPorBolas: l10n.colBasesPorBolas,
    ponches: l10n.colPonches,
    total: l10n.colTotal,
    totales: l10n.filaTotales,
    sinTurnos: l10n.boxScoreVacio,
    pie: l10n.exportarPie,
    notas: notaBoxScore(l10n, datos),
  );
}
