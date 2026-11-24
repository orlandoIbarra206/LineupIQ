import 'package:flutter/material.dart';

import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';

/// Texto en español de las enumeraciones de un juego.
extension EtiquetasJuego on AppLocalizations {
  String etiquetaEstado(EstadoJuego estado) => switch (estado) {
    EstadoJuego.programado => estadoJuegoProgramado,
    EstadoJuego.enCurso => estadoJuegoEnCurso,
    EstadoJuego.finalizado => estadoJuegoFinalizado,
    EstadoJuego.cancelado => estadoJuegoCancelado,
  };

  String etiquetaCategoria(CategoriaJuego categoria) => switch (categoria) {
    CategoriaJuego.temporada => categoriaTemporada,
    CategoriaJuego.amistoso => categoriaAmistoso,
  };

  String etiquetaCondicion({required bool somosLocales}) =>
      somosLocales ? condicionLocal : condicionVisitante;

  /// "Ganado", "Perdido" o "Empate" según las carreras de cada equipo.
  String etiquetaResultado(int nosotros, int rival) {
    if (nosotros > rival) return resultadoGanado;
    if (nosotros < rival) return resultadoPerdido;
    return resultadoEmpate;
  }
}

/// Tono del pill de resultado de un juego finalizado.
LiqPillTone tonoDeResultado(int nosotros, int rival) {
  if (nosotros > rival) return LiqPillTone.success;
  if (nosotros < rival) return LiqPillTone.danger;
  return LiqPillTone.neutral;
}

/// Tono del pill de estado de un juego.
LiqPillTone tonoDeEstado(EstadoJuego estado) => switch (estado) {
  EstadoJuego.programado => LiqPillTone.neutral,
  EstadoJuego.enCurso => LiqPillTone.accent,
  EstadoJuego.finalizado => LiqPillTone.success,
  EstadoJuego.cancelado => LiqPillTone.danger,
};

/// "sáb, 6 jun" en español, según la localización de Material.
String formatearFecha(BuildContext context, DateTime fecha) =>
    MaterialLocalizations.of(context).formatMediumDate(fecha);

String formatearHora(BuildContext context, DateTime fecha) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(fecha),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

/// Fecha y hora de un juego en la zona horaria del teléfono.
String formatearFechaHora(BuildContext context, Juego juego) {
  final DateTime local = juego.fechaHora.toLocal();
  return context.l10n.juegoFechaHora(
    formatearFecha(context, local),
    formatearHora(context, local),
  );
}
