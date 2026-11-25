import 'enums.dart';

/// Entradas de un juego nuevo.
const int entradasPorOmision = 7;

/// Bateadores en el orden de un juego nuevo (10: la liga juega con jardinero
/// extra).
const int bateadoresPorOmision = 10;

/// Un tramo de la regla de misericordia: desde que se completan [entradas],
/// una diferencia de [diferencia] carreras o más termina el juego.
final class TramoMisericordia {
  const TramoMisericordia({required this.entradas, required this.diferencia});

  final int entradas;
  final int diferencia;
}

/// La regla de misericordia que se cumple en este momento.
final class Misericordia {
  const Misericordia({
    required this.entradas,
    required this.diferencia,
    required this.ganamos,
  });

  /// Entradas completas que lleva el juego.
  final int entradas;

  /// Carreras de diferencia que hay ahora.
  final int diferencia;

  /// Quién va ganando: nosotros (`true`) o el rival.
  final bool ganamos;
}

/// Las reglas de la liga para una modalidad: cuántas entradas se juegan, cuántos
/// bateadores van en el orden, si hay bateador designado y robos, y cuándo
/// termina un juego por diferencia de carreras.
///
/// Son **datos confirmados por el usuario** (su liga), no valores inventados.
/// Fastpitch y Slowpitch comparten las mismas reglas (confirmado por el
/// usuario); si la liga las distingue algún día, se cambia solo [de].
final class ReglasModalidad {
  const ReglasModalidad({
    required this.entradas,
    required this.bateadoresEnOrden,
    required this.bateadorDesignado,
    required this.permiteRobos,
    required this.misericordia,
  });

  /// Entradas por omisión (configurable en cada juego).
  final int entradas;

  /// Bateadores en el orden por omisión (configurable en cada juego).
  final int bateadoresEnOrden;

  /// Si la liga usa bateador designado. No: no se ofrece como posición.
  final bool bateadorDesignado;

  /// Si se permite robar base.
  final bool permiteRobos;

  /// Los tramos de la regla de misericordia, de menos a más entradas.
  final List<TramoMisericordia> misericordia;

  /// Las reglas de la liga del usuario: 7 entradas, 10 bateadores, sin bateador
  /// designado, con robos y misericordia de 15 carreras al completar la 3.ª
  /// entrada y de 10 al completar la 5.ª.
  static const ReglasModalidad liga = ReglasModalidad(
    entradas: entradasPorOmision,
    bateadoresEnOrden: bateadoresPorOmision,
    bateadorDesignado: false,
    permiteRobos: true,
    misericordia: <TramoMisericordia>[
      TramoMisericordia(entradas: 3, diferencia: 15),
      TramoMisericordia(entradas: 5, diferencia: 10),
    ],
  );

  static ReglasModalidad de(TipoJuego tipo) => switch (tipo) {
    TipoJuego.fastpitch || TipoJuego.slowpitch => liga,
  };

  /// Las posiciones que se ofrecen al registrar un jugador.
  List<Posicion> get posiciones => <Posicion>[
    for (final Posicion p in Posicion.values)
      if (bateadorDesignado || p != Posicion.bateadorDesignado) p,
  ];

  /// La diferencia de carreras que termina el juego cuando van
  /// [entradasCompletas] entradas completas, o `null` si todavía no hay regla
  /// que aplique. Cada tramo vale desde su entrada en adelante y manda el más
  /// exigente que ya aplica (el de menor diferencia).
  int? diferenciaParaTerminar(int entradasCompletas) {
    int? menor;
    for (final TramoMisericordia t in misericordia) {
      if (entradasCompletas >= t.entradas &&
          (menor == null || t.diferencia < menor)) {
        menor = t.diferencia;
      }
    }
    return menor;
  }

  /// La misericordia que se cumple con este marcador, o `null`.
  Misericordia? misericordiaCumplida({
    required int entradasCompletas,
    required int nosotros,
    required int rival,
  }) {
    final int? limite = diferenciaParaTerminar(entradasCompletas);
    if (limite == null) return null;
    final int diferencia = (nosotros - rival).abs();
    if (diferencia < limite) return null;
    return Misericordia(
      entradas: entradasCompletas,
      diferencia: diferencia,
      ganamos: nosotros > rival,
    );
  }
}
