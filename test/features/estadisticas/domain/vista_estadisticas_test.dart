import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/features/estadisticas/domain/filtro_estadisticas.dart';
import 'package:lineupiq/features/estadisticas/domain/formato_estadistico.dart';
import 'package:lineupiq/features/estadisticas/domain/juego_con_turnos.dart';
import 'package:lineupiq/features/estadisticas/domain/vista_estadisticas.dart';

import '../../../support/eventos.dart';

const TipoResultado s = TipoResultado.sencillo;
const TipoResultado d = TipoResultado.doble;
const TipoResultado hr = TipoResultado.homerun;
const TipoResultado k = TipoResultado.ponche;
const TipoResultado o = TipoResultado.out;
const TipoResultado bb = TipoResultado.basePorBolas;

/// Un juego de ejemplo. Las fechas van a mediodía de un miércoles para que la
/// zona horaria de quien corre la prueba no las mueva de semana.
Juego juego(
  String id,
  DateTime fecha, {
  CategoriaJuego categoria = CategoriaJuego.temporada,
  TipoJuego tipo = TipoJuego.slowpitch,
  EstadoJuego estado = EstadoJuego.finalizado,
}) => Juego(
  id: id,
  equipoId: 'equipo',
  categoria: categoria,
  tipoJuego: tipo,
  rival: 'Rival $id',
  fechaHora: fecha,
  estado: estado,
  somosLocales: true,
  entradasProgramadas: 7,
  bateadoresEnOrden: 9,
);

/// Turnos de un juego, con la secuencia en el orden dado.
List<EventoTurno> turnos(String juegoId, List<(String, TipoResultado)> lista) =>
    <EventoTurno>[
      for (int i = 0; i < lista.length; i++)
        eventoSimple(
          lista[i].$2,
          jugadorId: lista[i].$1,
          secuencia: i + 1,
          juegoId: juegoId,
        ),
    ];

// Los miércoles de tres semanas seguidas (el lunes 1 de junio de 2026 es lunes).
final DateTime semana1 = DateTime(2026, 6, 3, 12);
final DateTime semana2 = DateTime(2026, 6, 10, 12);
final DateTime semana3 = DateTime(2026, 6, 17, 12);

void main() {
  group('juegosConTurnos', () {
    test('solo entran los juegos que empezaron y tienen algo anotado', () {
      final List<JuegoConTurnos> lista = juegosConTurnos(
        juegos: <Juego>[
          juego('tarde', semana2),
          juego('programado', semana1, estado: EstadoJuego.programado),
          juego('cancelado', semana1, estado: EstadoJuego.cancelado),
          juego('vacio', semana1), // finalizado sin un solo turno
          juego('temprano', semana1, estado: EstadoJuego.enCurso),
        ],
        eventos: <EventoTurno>[
          ...turnos('tarde', <(String, TipoResultado)>[('ana', s)]),
          ...turnos('temprano', <(String, TipoResultado)>[('ana', k)]),
        ],
        carrerasRival: const <CarreraRival>[],
      );

      // Del más antiguo al más reciente.
      expect(lista.map((JuegoConTurnos j) => j.juego.id), <String>[
        'temprano',
        'tarde',
      ]);
    });

    test('un juego sin turnos pero con carreras del rival sí cuenta', () {
      final List<JuegoConTurnos> lista = juegosConTurnos(
        juegos: <Juego>[juego('j', semana1)],
        eventos: const <EventoTurno>[],
        carrerasRival: const <CarreraRival>[
          CarreraRival(juegoId: 'j', entrada: 1, carreras: 3),
        ],
      );

      expect(lista.single.marcador.rival, 3);
      expect(lista.single.marcador.nosotros, 0);
    });

    test('el marcador suma las carreras de cada turno y las del rival', () {
      final List<JuegoConTurnos> lista = juegosConTurnos(
        juegos: <Juego>[juego('j', semana1)],
        eventos: <EventoTurno>[
          eventoSimple(hr, juegoId: 'j', anotadas: 1),
          eventoSimple(hr, juegoId: 'j', secuencia: 2, anotadas: 2),
        ],
        carrerasRival: const <CarreraRival>[
          CarreraRival(juegoId: 'j', entrada: 1, carreras: 1),
        ],
      );

      expect(lista.single.marcador.nosotros, 3);
      expect(lista.single.marcador.rival, 1);
    });
  });

  group('seleccionarJuegos', () {
    // Siete juegos de temporada (alternando modalidad) y uno amistoso.
    final List<JuegoConTurnos> todos = juegosConTurnos(
      juegos: <Juego>[
        for (int i = 1; i <= 7; i++)
          juego(
            't$i',
            DateTime(2026, 6, i, 12),
            tipo: i.isEven ? TipoJuego.fastpitch : TipoJuego.slowpitch,
          ),
        juego(
          'a1',
          DateTime(2026, 6, 20, 12),
          categoria: CategoriaJuego.amistoso,
        ),
      ],
      eventos: <EventoTurno>[
        for (final String id in <String>[
          't1',
          't2',
          't3',
          't4',
          't5',
          't6',
          't7',
          'a1',
        ])
          ...turnos(id, <(String, TipoResultado)>[('ana', s)]),
      ],
      carrerasRival: const <CarreraRival>[],
    );

    List<String> ids(FiltroStats f) => seleccionarJuegos(
      todos,
      f,
    ).map((JuegoConTurnos j) => j.juego.id).toList();

    test(
      'Temporada deja fuera los amistosos y Amistosos solo los deja a ellos',
      () {
        expect(ids(const FiltroStats()), <String>[
          't1',
          't2',
          't3',
          't4',
          't5',
          't6',
          't7',
        ]);
        expect(
          ids(const FiltroStats(alcance: AlcanceStats.amistosos)),
          <String>['a1'],
        );
      },
    );

    test('Últimos 5 toma los cinco juegos de temporada más recientes', () {
      expect(ids(const FiltroStats(alcance: AlcanceStats.ultimos5)), <String>[
        't3',
        't4',
        't5',
        't6',
        't7',
      ]);
    });

    test('la modalidad se aplica antes de tomar los últimos 5', () {
      // Slowpitch: t1, t3, t5, t7 (solo cuatro): entran todos.
      expect(
        ids(
          const FiltroStats(
            alcance: AlcanceStats.ultimos5,
            modalidad: TipoJuego.slowpitch,
          ),
        ),
        <String>['t1', 't3', 't5', 't7'],
      );
      expect(ids(const FiltroStats(modalidad: TipoJuego.fastpitch)), <String>[
        't2',
        't4',
        't6',
      ]);
    });

    test('las modalidades disponibles ignoran la que está elegida', () {
      expect(modalidadesDisponibles(todos, AlcanceStats.temporada), <TipoJuego>{
        TipoJuego.slowpitch,
        TipoJuego.fastpitch,
      });
      // Los amistosos de este ejemplo son todos slowpitch.
      expect(modalidadesDisponibles(todos, AlcanceStats.amistosos), <TipoJuego>{
        TipoJuego.slowpitch,
      });
    });
  });

  group('VistaEstadisticas', () {
    List<JuegoConTurnos> armar(
      List<Juego> juegos,
      List<EventoTurno> eventos, [
      List<CarreraRival> rival = const <CarreraRival>[],
    ]) =>
        juegosConTurnos(juegos: juegos, eventos: eventos, carrerasRival: rival);

    test('sin turnos no hay datos y el récord está en cero', () {
      final VistaEstadisticas v = VistaEstadisticas.de(
        const <JuegoConTurnos>[],
        const FiltroStats(),
      );

      expect(v.sinDatos, isTrue);
      expect(v.record.total, 0);
      expect(v.serieSemanal, isEmpty);
      expect(v.liderId, isNull);
      expect(v.cambioSemanal, isNull);
      expect(v.variasModalidades, isFalse);
    });

    test('suma los turnos de todos los juegos del filtro', () {
      final VistaEstadisticas v = VistaEstadisticas.de(
        armar(
          <Juego>[juego('a', semana1), juego('b', semana2)],
          <EventoTurno>[
            ...turnos('a', <(String, TipoResultado)>[('ana', s), ('beto', k)]),
            ...turnos('b', <(String, TipoResultado)>[('ana', d), ('beto', o)]),
          ],
        ),
        const FiltroStats(),
      );

      expect(v.equipo.turnos, 4);
      expect(v.equipo.hits, 2);
      expect(formatearPromedio(v.equipo.avg), '.500');
      expect(formatearPromedio(v.deJugador('ana').avg), '1.000');
      expect(formatearPromedio(v.deJugador('beto').avg), '.000');
      // Quien no bateó no tiene datos: se ve "—", no ".000".
      expect(formatearPromedio(v.deJugador('nadie').avg), '—');
    });

    test('el récord cuenta solo los juegos finalizados', () {
      final List<JuegoConTurnos> todos = armar(
        <Juego>[
          juego('gana', semana1),
          juego('pierde', semana1),
          juego('empata', semana1),
          juego('sigue', semana1, estado: EstadoJuego.enCurso),
        ],
        <EventoTurno>[
          eventoSimple(hr, juegoId: 'gana', anotadas: 3),
          eventoSimple(k, juegoId: 'pierde'),
          eventoSimple(k, juegoId: 'empata'),
          eventoSimple(hr, juegoId: 'sigue', anotadas: 1),
        ],
        const <CarreraRival>[
          CarreraRival(juegoId: 'gana', entrada: 1, carreras: 1),
          CarreraRival(juegoId: 'pierde', entrada: 1, carreras: 2),
          CarreraRival(juegoId: 'sigue', entrada: 1, carreras: 5),
        ],
      );

      final VistaEstadisticas v = VistaEstadisticas.de(
        todos,
        const FiltroStats(),
      );

      expect(v.record.ganados, 1); // 3 a 1
      expect(v.record.perdidos, 1); // 0 a 2
      expect(v.record.empatados, 1); // 0 a 0, con un turno anotado
      expect(v.record.total, 3); // el juego en curso no cuenta
      // Pero sus turnos sí cuentan para los promedios.
      expect(v.equipo.turnos, 4);
    });

    test('el líder exige un mínimo de turnos y desempata de forma estable', () {
      final VistaEstadisticas v = VistaEstadisticas.de(
        armar(
          <Juego>[juego('a', semana1)],
          turnos('a', <(String, TipoResultado)>[
            // Ana: 1 de 1 (no llega al mínimo).
            ('ana', s),
            // Beto: 2 de 3.
            ('beto', s),
            ('beto', s),
            ('beto', k),
            // Carla: 2 de 3 también; mismo AVG y mismos turnos que Beto.
            ('carla', s),
            ('carla', s),
            ('carla', o),
          ]),
        ),
        const FiltroStats(),
      );

      expect(v.deJugador('ana').alBat, lessThan(minimoAlBatParaLider));
      // Empate total entre Beto y Carla: gana el id menor.
      expect(v.liderId, 'beto');
    });

    test('sin nadie con el mínimo de turnos no hay líder', () {
      final VistaEstadisticas v = VistaEstadisticas.de(
        armar(<Juego>[
          juego('a', semana1),
        ], turnos('a', <(String, TipoResultado)>[('ana', s), ('ana', s)])),
        const FiltroStats(),
      );

      expect(v.liderId, isNull);
    });

    test('la serie semanal calcula el AVG de cada semana y su cambio', () {
      final VistaEstadisticas v = VistaEstadisticas.de(
        armar(
          <Juego>[
            juego('a', semana1),
            juego('b', semana2),
            juego('c', semana3),
          ],
          <EventoTurno>[
            // Semana 1: 1 de 2 (.500).
            ...turnos('a', <(String, TipoResultado)>[('ana', s), ('ana', k)]),
            // Semana 2: 3 de 4 (.750).
            ...turnos('b', <(String, TipoResultado)>[
              ('ana', s),
              ('ana', s),
              ('ana', d),
              ('ana', o),
            ]),
            // Semana 3: 1 de 4 (.250).
            ...turnos('c', <(String, TipoResultado)>[
              ('ana', s),
              ('ana', o),
              ('ana', o),
              ('ana', k),
            ]),
          ],
        ),
        const FiltroStats(),
      );

      expect(v.serieSemanal.map((PuntoSemanal p) => p.avg), <double>[
        0.5,
        0.75,
        0.25,
      ]);
      expect(v.serieSemanal.first.inicioSemana, DateTime(2026, 6));
      expect(v.cambioSemanal, closeTo(-0.5, 1e-9));
      expect(formatearCambio(v.cambioSemanal!), '−.500');
    });

    test('una semana sin turnos oficiales no pone un punto en la gráfica', () {
      final VistaEstadisticas v = VistaEstadisticas.de(
        armar(
          <Juego>[juego('a', semana1), juego('b', semana2)],
          <EventoTurno>[
            ...turnos('a', <(String, TipoResultado)>[('ana', s)]),
            // Solo bases por bolas: 0 turnos oficiales, no hay AVG.
            ...turnos('b', <(String, TipoResultado)>[('ana', bb)]),
          ],
        ),
        const FiltroStats(),
      );

      expect(v.serieSemanal, hasLength(1));
      expect(v.cambioSemanal, isNull);
    });

    test('la gráfica conserva solo las últimas semanas', () {
      final List<Juego> juegos = <Juego>[
        for (int i = 0; i < 10; i++)
          juego('j$i', DateTime(2026, 6, 3 + 7 * i, 12)),
      ];
      final VistaEstadisticas v = VistaEstadisticas.de(
        armar(juegos, <EventoTurno>[
          for (final Juego j in juegos)
            ...turnos(j.id, <(String, TipoResultado)>[('ana', s)]),
        ]),
        const FiltroStats(),
      );

      expect(v.serieSemanal, hasLength(semanasEnGrafica));
      // Quedan las más recientes.
      expect(
        v.serieSemanal.last.inicioSemana,
        inicioDeSemana(DateTime(2026, 6, 3 + 7 * 9, 12)),
      );
    });

    test('el filtro de modalidad separa Fastpitch y Slowpitch', () {
      final List<JuegoConTurnos> todos = armar(
        <Juego>[
          juego('lento', semana1),
          juego('rapido', semana2, tipo: TipoJuego.fastpitch),
        ],
        <EventoTurno>[
          ...turnos('lento', <(String, TipoResultado)>[('ana', s)]),
          ...turnos('rapido', <(String, TipoResultado)>[('ana', k)]),
        ],
      );

      final VistaEstadisticas lento = VistaEstadisticas.de(
        todos,
        const FiltroStats(modalidad: TipoJuego.slowpitch),
      );
      final VistaEstadisticas rapido = VistaEstadisticas.de(
        todos,
        const FiltroStats(modalidad: TipoJuego.fastpitch),
      );
      final VistaEstadisticas juntas = VistaEstadisticas.de(
        todos,
        const FiltroStats(),
      );

      expect(formatearPromedio(lento.equipo.avg), '1.000');
      expect(formatearPromedio(rapido.equipo.avg), '.000');
      expect(formatearPromedio(juntas.equipo.avg), '.500');
      // El filtro de modalidad sigue disponible aunque haya una elegida.
      expect(lento.variasModalidades, isTrue);
    });
  });

  group('tendenciaDeJugador', () {
    test('acumula el AVG juego a juego y salta los juegos sin turnos', () {
      final List<JuegoConTurnos> juegos = juegosConTurnos(
        juegos: <Juego>[
          juego('a', semana1),
          juego('b', semana2),
          juego('c', semana3),
        ],
        eventos: <EventoTurno>[
          ...turnos('a', <(String, TipoResultado)>[('ana', s), ('ana', k)]),
          // Ana no juega el segundo.
          ...turnos('b', <(String, TipoResultado)>[('beto', s)]),
          ...turnos('c', <(String, TipoResultado)>[('ana', s), ('ana', s)]),
        ],
        carrerasRival: const <CarreraRival>[],
      );

      final List<PuntoTendencia> t = tendenciaDeJugador(juegos, 'ana');

      expect(t.map((PuntoTendencia p) => p.avg), <double>[0.5, 0.75]);
    });

    test('un jugador sin turnos oficiales no tiene tendencia', () {
      final List<JuegoConTurnos> juegos = juegosConTurnos(
        juegos: <Juego>[juego('a', semana1)],
        eventos: turnos('a', <(String, TipoResultado)>[('ana', bb)]),
        carrerasRival: const <CarreraRival>[],
      );

      expect(tendenciaDeJugador(juegos, 'ana'), isEmpty);
    });
  });

  group('destacadoDelJuego', () {
    JuegoConTurnos de(List<(String, TipoResultado)> lista) => juegosConTurnos(
      juegos: <Juego>[juego('j', semana1)],
      eventos: turnos('j', lista),
      carrerasRival: const <CarreraRival>[],
    ).single;

    test('es quien más hits conectó', () {
      final destacado = destacadoDelJuego(
        de(<(String, TipoResultado)>[
          ('ana', s),
          ('beto', s),
          ('beto', d),
          ('ana', k),
        ]),
      );

      expect(destacado?.jugadorId, 'beto');
      expect(destacado?.hits, 2);
      expect(destacado?.alBat, 2);
    });

    test('con empate de hits gana el id menor', () {
      final destacado = destacadoDelJuego(
        de(<(String, TipoResultado)>[('zoe', s), ('ana', s)]),
      );

      expect(destacado?.jugadorId, 'ana');
    });

    test('si nadie conectó hit no hay destacado', () {
      expect(
        destacadoDelJuego(
          de(<(String, TipoResultado)>[('ana', k), ('beto', bb)]),
        ),
        isNull,
      );
    });
  });

  group('inicioDeSemana', () {
    test('es el lunes a medianoche, sea cual sea el día', () {
      final DateTime lunes = DateTime(2026, 6);
      for (int dia = 1; dia <= 7; dia++) {
        expect(
          inicioDeSemana(DateTime(2026, 6, dia, 15, 30)),
          lunes,
          reason: 'día $dia',
        );
      }
      expect(inicioDeSemana(DateTime(2026, 6, 8, 0, 1)), DateTime(2026, 6, 8));
    });
  });

  group('formatearCambio', () {
    test('lleva signo y usa el menos verdadero', () {
      expect(formatearCambio(0.024), '+.024');
      expect(formatearCambio(-0.012), '−.012');
      expect(formatearCambio(0.25), '+.250');
    });

    test('un cambio que se redondea a cero no lleva signo', () {
      expect(formatearCambio(0), '.000');
      expect(formatearCambio(0.0004), '.000');
      expect(formatearCambio(-0.0004), '.000');
    });
  });
}
