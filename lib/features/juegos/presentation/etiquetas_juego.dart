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
