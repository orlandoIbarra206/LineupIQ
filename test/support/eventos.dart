import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/features/captura/domain/jugada.dart';
import 'package:lineupiq/features/captura/domain/maquina_juego.dart';
import 'package:lineupiq/features/captura/domain/situacion_juego.dart';

/// Convierte un evento por guardar en uno ya guardado (para pruebas).
EventoTurno comoEvento(NuevoEventoTurno n, int secuencia) => EventoTurno(
  id: 'evento-$secuencia',
  secuencia: secuencia,
  marcaTiempo: DateTime.utc(2026, 5, 1, 12, 0, secuencia),
  juegoId: n.juegoId,
  jugadorId: n.jugadorId,
  resultado: n.resultado,
  entrada: n.entrada,
  mitad: n.mitad,
  outsAntes: n.outsAntes,
  outsGenerados: n.outsGenerados,
  carrerasAnotadas: n.carrerasAnotadas,
  carrerasImpulsadas: n.carrerasImpulsadas,
  movimientos: n.movimientos,
);

/// Evento mínimo para probar estadísticas (no usa movimientos).
EventoTurno eventoSimple(
  TipoResultado resultado, {
  String jugadorId = 'j1',
  int secuencia = 1,
  int impulsadas = 0,
  int anotadas = 0,
  String juegoId = 'juego',
}) => EventoTurno(
  id: 'e-$juegoId-$jugadorId-$secuencia',
  secuencia: secuencia,
  marcaTiempo: DateTime.utc(2026, 5, 1),
  juegoId: juegoId,
  jugadorId: jugadorId,
  resultado: resultado,
  entrada: 1,
  mitad: Mitad.alta,
  outsAntes: 0,
  outsGenerados: 0,
  carrerasAnotadas: anotadas,
  carrerasImpulsadas: impulsadas,
  movimientos: const <MovimientoCorredor>[],
);

/// Una jugada de una secuencia: quién batea y qué resultado tiene.
typedef Turno = (String bateador, TipoResultado resultado);

/// Resultado de simular una secuencia con las reglas estándar.
final class Simulacion {
  const Simulacion(this.eventos, this.situaciones);

  /// Eventos tal como se guardarían (secuencia 1, 2, 3…).
  final List<EventoTurno> eventos;

  /// `situaciones[k]` es la situación después de `k` jugadas (`[0]` = inicial).
  final List<SituacionJuego> situaciones;
}

/// Juega [turnos] con las reglas estándar, desde el inicio del juego.
Simulacion simular(List<Turno> turnos, {Mitad mitad = Mitad.alta}) {
  SituacionJuego situacion = const SituacionJuego();
  final List<SituacionJuego> situaciones = <SituacionJuego>[situacion];
  final List<EventoTurno> eventos = <EventoTurno>[];
  for (final (String bateador, TipoResultado resultado) in turnos) {
    final Jugada jugada = MaquinaJuego.resolver(situacion, resultado, bateador);
    eventos.add(
      comoEvento(
        MaquinaJuego.construirEvento(
          juegoId: 'juego',
          mitad: mitad,
          situacion: situacion,
          jugada: jugada,
        ),
        eventos.length + 1,
      ),
    );
    situacion = MaquinaJuego.aplicar(situacion, jugada);
    situaciones.add(situacion);
  }
  return Simulacion(eventos, situaciones);
}
