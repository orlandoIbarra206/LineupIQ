import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../captura/domain/marcador.dart';

/// Un juego que ya empezó con sus turnos y su marcador: la unidad con la que se
/// calculan las estadísticas.
final class JuegoConTurnos {
  const JuegoConTurnos({
    required this.juego,
    required this.eventos,
    required this.marcador,
  });

  final Juego juego;

  /// Turnos vigentes, por secuencia.
  final List<EventoTurno> eventos;
  final Marcador marcador;

  bool get finalizado => juego.estado == EstadoJuego.finalizado;
}

/// Une los juegos del equipo con sus turnos y carreras del rival.
///
/// Solo entran los juegos que ya empezaron (en curso o finalizados) y que
/// tienen algo anotado: un juego terminado sin un solo turno ni carrera no es
/// un "0 a 0" real, así que no cuenta para el récord ni para los promedios.
/// El resultado va del juego más antiguo al más reciente.
List<JuegoConTurnos> juegosConTurnos({
  required Iterable<Juego> juegos,
  required Iterable<EventoTurno> eventos,
  required Iterable<CarreraRival> carrerasRival,
}) {
  final Map<String, List<EventoTurno>> eventosPorJuego =
      <String, List<EventoTurno>>{};
  for (final EventoTurno e in eventos) {
    eventosPorJuego.putIfAbsent(e.juegoId, () => <EventoTurno>[]).add(e);
  }
  final Map<String, List<CarreraRival>> rivalPorJuego =
      <String, List<CarreraRival>>{};
  for (final CarreraRival c in carrerasRival) {
    rivalPorJuego.putIfAbsent(c.juegoId, () => <CarreraRival>[]).add(c);
  }

  final List<JuegoConTurnos> resultado = <JuegoConTurnos>[];
  for (final Juego j in juegos) {
    if (j.estado != EstadoJuego.enCurso && j.estado != EstadoJuego.finalizado) {
      continue;
    }
    final List<EventoTurno> propios = <EventoTurno>[...?eventosPorJuego[j.id]]
      ..sort(
        (EventoTurno a, EventoTurno b) => a.secuencia.compareTo(b.secuencia),
      );
    final List<CarreraRival> rival = rivalPorJuego[j.id] ?? <CarreraRival>[];
    final bool conDatos =
        propios.isNotEmpty || rival.any((CarreraRival c) => c.carreras > 0);
    if (!conDatos) continue;
    resultado.add(
      JuegoConTurnos(
        juego: j,
        eventos: propios,
        marcador: Marcador.de(propios, rival),
      ),
    );
  }
  resultado.sort(
    (JuegoConTurnos a, JuegoConTurnos b) =>
        a.juego.fechaHora.compareTo(b.juego.fechaHora),
  );
  return resultado;
}
