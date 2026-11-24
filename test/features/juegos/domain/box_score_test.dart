import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/features/captura/domain/marcador.dart';
import 'package:lineupiq/features/estadisticas/domain/juego_con_turnos.dart';
import 'package:lineupiq/features/juegos/domain/box_score.dart';

import '../../../support/eventos.dart';

Juego juego({bool locales = true, int entradas = 7}) => Juego(
  id: 'juego',
  equipoId: 'equipo',
  categoria: CategoriaJuego.temporada,
  tipoJuego: TipoJuego.slowpitch,
  rival: 'Cuervos',
  fechaHora: DateTime.utc(2026, 6, 6, 18),
  estado: EstadoJuego.finalizado,
  somosLocales: locales,
  entradasProgramadas: entradas,
  bateadoresEnOrden: 9,
);

Jugador jugador(String id, String nombre) => Jugador(
  id: id,
  equipoId: 'equipo',
  nombre: nombre,
  posicion: Posicion.pitcher,
);

JuegoConTurnos conTurnos(
  Juego j,
  List<EventoTurno> eventos, [
  List<CarreraRival> rival = const <CarreraRival>[],
]) => JuegoConTurnos(
  juego: j,
  eventos: eventos,
  marcador: Marcador.de(eventos, rival),
);

void main() {
  final Map<String, Jugador> jugadores = <String, Jugador>{
    'ana': jugador('ana', 'Ana'),
    'beto': jugador('beto', 'Beto'),
    'carla': jugador('carla', 'Carla'),
  };
  const TipoResultado s = TipoResultado.sencillo;
  const TipoResultado hr = TipoResultado.homerun;
  const TipoResultado k = TipoResultado.ponche;
  const TipoResultado bb = TipoResultado.basePorBolas;

  group('construirBoxScore', () {
    test('lleva a cada bateador en el orden al bat con sus números', () {
      // Ana jonrón (1 carrera, 1 impulsada); Beto sencillo; Carla ponche;
      // Ana base por bolas.
      final DatosBoxScore d = construirBoxScore(
        juego: conTurnos(
          juego(),
          simular(<Turno>[
            ('ana', hr),
            ('beto', s),
            ('carla', k),
            ('ana', bb),
          ], mitad: Mitad.baja).eventos,
        ),
        orden: <String>['ana', 'beto', 'carla'],
        jugadores: jugadores,
        nombreEquipo: 'Halcones',
      );

      expect(d.bateadores.map((LineaBateador l) => l.nombre), <String>[
        'Ana',
        'Beto',
        'Carla',
      ]);
      final LineaBateador ana = d.bateadores[0];
      // La base por bolas no cuenta como turno oficial.
      expect(ana.alBat, 1);
      expect(ana.hits, 1);
      expect(ana.carreras, 1);
      expect(ana.impulsadas, 1);
      expect(ana.basesPorBolas, 1);
      expect(d.bateadores[1].hits, 1);
      expect(d.bateadores[2].ponches, 1);
    });

    test('los totales suman a todos y su R cuadra con el marcador', () {
      final DatosBoxScore d = construirBoxScore(
        juego: conTurnos(
          juego(),
          simular(<Turno>[
            ('ana', hr),
            ('beto', hr),
            ('carla', k),
          ], mitad: Mitad.baja).eventos,
        ),
        orden: <String>['ana', 'beto', 'carla'],
        jugadores: jugadores,
        nombreEquipo: 'Halcones',
      );

      expect(d.totales.alBat, 3);
      expect(d.totales.hits, 2);
      expect(d.totales.carreras, 2);
      expect(d.totales.carreras, d.nosotros);
      expect(d.totales.impulsadas, 2);
      expect(d.totales.ponches, 1);
      expect(d.totales.nombre, isEmpty);
    });

    test('quien batea y no está en el orden va al final; sin nombre, "—"', () {
      final DatosBoxScore d = construirBoxScore(
        juego: conTurnos(
          juego(),
          simular(<Turno>[
            ('ana', s),
            ('desconocido', s),
          ], mitad: Mitad.baja).eventos,
        ),
        orden: <String>['ana', 'beto'],
        jugadores: jugadores,
        nombreEquipo: 'Halcones',
      );

      // Beto está en el orden pero no bateó: aparece con ceros (0 turnos).
      expect(d.bateadores.map((LineaBateador l) => l.nombre), <String>[
        'Ana',
        'Beto',
        '—',
      ]);
      expect(d.bateadores[1].alBat, 0);
      expect(d.bateadores[2].hits, 1);
    });

    test('el visitante va arriba en el marcador por entrada', () {
      List<String> nombres(bool locales) => construirBoxScore(
        juego: conTurnos(
          juego(locales: locales),
          simular(<Turno>[
            ('ana', s),
          ], mitad: locales ? Mitad.baja : Mitad.alta).eventos,
        ),
        orden: <String>['ana'],
        jugadores: jugadores,
        nombreEquipo: 'Halcones',
      ).lineas.map((LineaEntradas l) => l.nombre).toList();

      expect(nombres(true), <String>['Cuervos', 'Halcones']);
      expect(nombres(false), <String>['Halcones', 'Cuervos']);
    });

    test('las entradas son las programadas o, si hubo más, las jugadas', () {
      DatosBoxScore con(
        int programadas,
        List<CarreraRival> rival, {
        int turnosEnPrimera = 1,
      }) => construirBoxScore(
        juego: conTurnos(juego(entradas: programadas), <EventoTurno>[
          for (int i = 0; i < turnosEnPrimera; i++)
            eventoSimple(s, secuencia: i + 1),
        ], rival),
        orden: <String>['j1'],
        jugadores: jugadores,
        nombreEquipo: 'Halcones',
      );

      final DatosBoxScore normal = con(7, const <CarreraRival>[]);
      expect(normal.entradas, 7);
      expect(normal.ultimaEntrada, 1);

      // Extra innings: el rival anotó en la 9.ª de un juego a 7.
      final DatosBoxScore extra = con(7, const <CarreraRival>[
        CarreraRival(juegoId: 'juego', entrada: 9, carreras: 2),
      ]);
      expect(extra.entradas, 9);
      expect(extra.ultimaEntrada, 9);
    });

    test('sin un solo turno no hay box score que mostrar', () {
      final DatosBoxScore d = construirBoxScore(
        juego: conTurnos(juego(), const <EventoTurno>[], const <CarreraRival>[
          CarreraRival(juegoId: 'juego', entrada: 1, carreras: 3),
        ]),
        orden: <String>['ana'],
        jugadores: jugadores,
        nombreEquipo: 'Halcones',
      );

      expect(d.sinTurnos, isTrue);
      expect(d.rival, 3);
      expect(d.nosotros, 0);
    });
  });
}
