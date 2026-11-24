import 'package:flutter/material.dart';

import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../equipo/presentation/etiquetas_equipo.dart';
import '../domain/filtro_estadisticas.dart';

/// Textos en español de los filtros de estadísticas.
extension EtiquetasEstadisticas on AppLocalizations {
  /// "Temporada", "Últimos 5" o "Amistosos".
  String etiquetaAlcance(AlcanceStats alcance) => switch (alcance) {
    AlcanceStats.temporada => statsAlcanceTemporada,
    AlcanceStats.ultimos5 => statsAlcanceUltimos5,
    AlcanceStats.amistosos => statsAlcanceAmistosos,
  };

  /// El título de la tarjeta de AVG de un jugador según el alcance.
  String etiquetaAvgAlcance(AlcanceStats alcance) => switch (alcance) {
    AlcanceStats.temporada => perfilAvgTemporada,
    AlcanceStats.ultimos5 => perfilAvgUltimos5,
    AlcanceStats.amistosos => perfilAvgAmistosos,
  };

  /// El filtro completo, para rotular números que dependen de él: "Temporada"
  /// o, con una modalidad elegida, "Temporada · Fastpitch".
  String etiquetaFiltro(FiltroStats filtro) {
    final TipoJuego? modalidad = filtro.modalidad;
    final String alcance = etiquetaAlcance(filtro.alcance);
    return modalidad == null
        ? alcance
        : '$alcance · ${etiquetaModalidad(modalidad)}';
  }

  /// Como [etiquetaAvgAlcance] pero con la modalidad elegida, si la hay.
  String etiquetaAvgFiltro(FiltroStats filtro) {
    final TipoJuego? modalidad = filtro.modalidad;
    final String avg = etiquetaAvgAlcance(filtro.alcance);
    return modalidad == null ? avg : '$avg · ${etiquetaModalidad(modalidad)}';
  }
}

/// Fecha corta para el eje de una gráfica: "1 jun".
String etiquetaFechaCorta(BuildContext context, DateTime fecha) =>
    MaterialLocalizations.of(context).formatShortMonthDay(fecha);
