import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/core/errors/falla.dart';
import 'package:lineupiq/features/captura/domain/jugada.dart';
import 'package:lineupiq/features/captura/domain/maquina_juego.dart';
import 'package:lineupiq/features/captura/domain/marcador.dart';
import 'package:lineupiq/features/captura/domain/situacion_juego.dart';
import 'package:lineupiq/features/estadisticas/domain/estadisticas_resumen.dart';
import 'package:lineupiq/features/estadisticas/domain/formato_estadistico.dart';

import '../../../support/eventos.dart';

const UbicacionCorredor bateo = UbicacionCorredor.bateo;
const UbicacionCorredor b1 = UbicacionCorredor.primera;
const UbicacionCorredor b2 = UbicacionCorredor.segunda;
const UbicacionCorredor b3 = UbicacionCorredor.tercera;
const UbicacionCorredor home = UbicacionCorredor.home;
const UbicacionCorredor fuera = UbicacionCorredor.out;

/// Situación de prueba. Los corredores se llaman r1, r2 y r3 según su base.
SituacionJuego sit({
  int outs = 0,
  bool primera = false,
  bool segunda = false,
  bool tercera = false,
  int entrada = 1,
  int turnos = 0,
  int carreras = 0,
}) => SituacionJuego(
  entrada: entrada,
  outs: outs,
  bases: Bases(
    primera: primera ? 'r1' : null,
    segunda: segunda ? 'r2' : null,
    tercera: tercera ? 'r3' : null,
  ),
  turnosAlBat: turnos,
  carrerasNosotros: carreras,
);

MovimientoCorredor mov(
  String id,
  UbicacionCorredor desde,
  UbicacionCorredor hasta,
) => MovimientoCorredor(jugadorId: id, desde: desde, hasta: hasta);

/// "r1:B1>B2" por movimiento, para comparar sin depender de las clases.
Map<String, String> destinos(Jugada j) => <String, String>{
  for (final MovimientoCorredor m in j.movimientos)
    m.jugadorId: '${m.desde.codigo}>${m.hasta.codigo}',
};

Jugada jugar(
  SituacionJuego s,
  TipoResultado r, {
  List<MovimientoCorredor>? correccion,
}) => MaquinaJuego.resolver(s, r, 'bat', correccion: correccion);

void main() {
  group('Bases y SituacionJuego', () {
    test('Bases lista los corredores de adelante hacia atrás', () {
      const Bases bases = Bases(primera: 'a', segunda: 'b', tercera: 'c');
      expect(bases.ocupadas, <(UbicacionCorredor, String)>[
        (b3, 'c'),
        (b2, 'b'),
        (b1, 'a'),
      ]);
      expect(bases.cantidad, 3);
      expect(Bases.vacias.estaVacia, isTrue);
    });

    test('Bases.desde ignora lo que no es una base', () {
      final Bases bases = Bases.desde(<UbicacionCorredor, String>{
        b1: 'a',
        home: 'x',
        fuera: 'y',
      });
      expect(bases, const Bases(primera: 'a'));
    });

    test('la igualdad compara el contenido', () {
      expect(const Bases(primera: 'a'), const Bases(primera: 'a'));
      expect(const Bases(primera: 'a'), isNot(const Bases(segunda: 'a')));
      expect(
        const Bases(primera: 'a').hashCode,
        const Bases(primera: 'a').hashCode,
      );
      expect(const SituacionJuego(), const SituacionJuego());
      expect(
        const SituacionJuego(outs: 1),
        isNot(const SituacionJuego(outs: 2)),
      );
      expect(const SituacionJuego().hashCode, const SituacionJuego().hashCode);
      expect(const SituacionJuego().toString(), contains('entrada: 1'));
      expect(const Bases(primera: 'a').toString(), contains('1B: a'));
    });
  });

  group('reglas estándar de avance', () {
    test('sencillo con bases vacías: el bateador llega a primera', () {
      final Jugada j = jugar(sit(), TipoResultado.sencillo);
      expect(destinos(j), <String, String>{'bat': 'BATEO>B1'});
      expect(j.outsGenerados, 0);
      expect(j.carrerasAnotadas, 0);

      final SituacionJuego despues = MaquinaJuego.aplicar(sit(), j);
      expect(despues.bases.primera, 'bat');
      expect(despues.outs, 0);
      expect(despues.turnosAlBat, 1);
    });

    test('sencillo con corredores en 1B y 3B: cada uno avanza una base', () {
      final Jugada j = jugar(
        sit(primera: true, tercera: true),
        TipoResultado.sencillo,
      );
      expect(destinos(j), <String, String>{
        'r3': 'B3>HOME',
        'r1': 'B1>B2',
        'bat': 'BATEO>B1',
      });
      expect(j.carrerasAnotadas, 1);
      expect(j.carrerasImpulsadas, 1);

      final SituacionJuego despues = MaquinaJuego.aplicar(
        sit(primera: true, tercera: true),
        j,
      );
      expect(despues.bases, const Bases(primera: 'bat', segunda: 'r1'));
      expect(despues.carrerasNosotros, 1);
    });

    test('doble: el corredor de 1B llega a 3B y el de 2B anota', () {
      final Jugada a = jugar(sit(primera: true), TipoResultado.doble);
      expect(destinos(a), <String, String>{'r1': 'B1>B3', 'bat': 'BATEO>B2'});
      expect(a.carrerasAnotadas, 0);

      final Jugada b = jugar(sit(segunda: true), TipoResultado.doble);
      expect(destinos(b), <String, String>{'r2': 'B2>HOME', 'bat': 'BATEO>B2'});
      expect(b.carrerasAnotadas, 1);
    });

    test(
      'doble con bases llenas: anotan 2 y quedan bateador en 2B y uno en 3B',
      () {
        final SituacionJuego s = sit(
          primera: true,
          segunda: true,
          tercera: true,
        );
        final Jugada j = jugar(s, TipoResultado.doble);
        expect(destinos(j), <String, String>{
          'r3': 'B3>HOME',
          'r2': 'B2>HOME',
          'r1': 'B1>B3',
          'bat': 'BATEO>B2',
        });
        expect(j.carrerasAnotadas, 2);
        expect(
          MaquinaJuego.aplicar(s, j).bases,
          const Bases(segunda: 'bat', tercera: 'r1'),
        );
      },
    );

    test('triple con bases llenas: anotan los tres', () {
      final SituacionJuego s = sit(primera: true, segunda: true, tercera: true);
      final Jugada j = jugar(s, TipoResultado.triple);
      expect(j.carrerasAnotadas, 3);
      expect(j.carrerasImpulsadas, 3);
      expect(MaquinaJuego.aplicar(s, j).bases, const Bases(tercera: 'bat'));
    });

    test('jonrón: anotan los corredores y el bateador', () {
      final SituacionJuego s = sit(segunda: true);
      final Jugada j = jugar(s, TipoResultado.homerun);
      expect(destinos(j), <String, String>{
        'r2': 'B2>HOME',
        'bat': 'BATEO>HOME',
      });
      expect(j.carrerasAnotadas, 2);
      expect(j.carrerasImpulsadas, 2);
      expect(MaquinaJuego.aplicar(s, j).bases.estaVacia, isTrue);
      expect(jugar(sit(), TipoResultado.homerun).carrerasAnotadas, 1);
    });

    group('base por bolas: solo avanzan los forzados', () {
      Map<String, String> bb(SituacionJuego s) =>
          destinos(jugar(s, TipoResultado.basePorBolas));

      test('bases vacías', () {
        expect(bb(sit()), <String, String>{'bat': 'BATEO>B1'});
      });
      test('corredor en 1B: pasa a 2B', () {
        expect(bb(sit(primera: true)), <String, String>{
          'r1': 'B1>B2',
          'bat': 'BATEO>B1',
        });
      });
      test('corredor solo en 2B: no está forzado', () {
        expect(bb(sit(segunda: true)), <String, String>{
          'r2': 'B2>B2',
          'bat': 'BATEO>B1',
        });
      });
      test('1B y 3B: avanza el de 1B; el de 3B se queda', () {
        final Jugada j = jugar(
          sit(primera: true, tercera: true),
          TipoResultado.basePorBolas,
        );
        expect(destinos(j), <String, String>{
          'r3': 'B3>B3',
          'r1': 'B1>B2',
          'bat': 'BATEO>B1',
        });
        expect(j.carrerasAnotadas, 0);
      });
      test('2B y 3B sin 1B: nadie está forzado', () {
        expect(bb(sit(segunda: true, tercera: true)), <String, String>{
          'r3': 'B3>B3',
          'r2': 'B2>B2',
          'bat': 'BATEO>B1',
        });
      });
      test('1B y 2B: avanzan los dos', () {
        expect(bb(sit(primera: true, segunda: true)), <String, String>{
          'r2': 'B2>B3',
          'r1': 'B1>B2',
          'bat': 'BATEO>B1',
        });
      });
      test('bases llenas: anota el de 3B y hay una carrera impulsada', () {
        final SituacionJuego s = sit(
          primera: true,
          segunda: true,
          tercera: true,
        );
        final Jugada j = jugar(s, TipoResultado.basePorBolas);
        expect(destinos(j), <String, String>{
          'r3': 'B3>HOME',
          'r2': 'B2>B3',
          'r1': 'B1>B2',
          'bat': 'BATEO>B1',
        });
        expect(j.carrerasAnotadas, 1);
        expect(j.carrerasImpulsadas, 1);
      });
    });

    test('error: avanzan una base, anota el de 3B y no hay impulsada', () {
      final Jugada j = jugar(sit(tercera: true), TipoResultado.error);
      expect(destinos(j), <String, String>{'r3': 'B3>HOME', 'bat': 'BATEO>B1'});
      expect(j.carrerasAnotadas, 1);
      expect(j.carrerasImpulsadas, 0);
    });

    test('ponche y out: el bateador sale y los corredores se quedan', () {
      final SituacionJuego s = sit(primera: true, tercera: true);
      for (final TipoResultado r in <TipoResultado>[
        TipoResultado.ponche,
        TipoResultado.out,
      ]) {
        final Jugada j = jugar(s, r);
        expect(destinos(j), <String, String>{
          'r3': 'B3>B3',
          'r1': 'B1>B1',
          'bat': 'BATEO>OUT',
        });
        expect(j.outsGenerados, 1);
        final SituacionJuego despues = MaquinaJuego.aplicar(s, j);
        expect(despues.outs, 1);
        expect(despues.bases, s.bases);
      }
    });

    test(
      'el tercer out limpia las bases, no anota y pasa a la siguiente entrada',
      () {
        final SituacionJuego s = sit(
          outs: 2,
          tercera: true,
          entrada: 3,
          turnos: 10,
          carreras: 4,
        );
        final Jugada j = jugar(s, TipoResultado.ponche);
        expect(j.carrerasAnotadas, 0);

        final SituacionJuego despues = MaquinaJuego.aplicar(s, j);
        expect(
          despues,
          const SituacionJuego(
            entrada: 4,
            turnosAlBat: 11,
            carrerasNosotros: 4,
          ),
        );
      },
    );
  });

  group('invariantes en todas las combinaciones', () {
    // 8 configuraciones de bases × 11 resultados × 3 cantidades de outs = 264.
    // De ellas, 19 no existen: 16 elevados de sacrificio (sin corredor en
    // tercera o con dos outs) y 3 jugadas de selección (bases vacías).
    test('cada jugada estándar es coherente y conserva a los jugadores', () {
      int comprobadas = 0;
      int noDisponibles = 0;
      for (int mascara = 0; mascara < 8; mascara++) {
        for (final TipoResultado r in TipoResultado.values.where(
          (TipoResultado t) => !t.esRobo,
        )) {
          for (int outs = 0; outs <= 2; outs++) {
            final SituacionJuego s = sit(
              outs: outs,
              primera: mascara & 1 != 0,
              segunda: mascara & 2 != 0,
              tercera: mascara & 4 != 0,
            );
            final String contexto = '$s con ${r.codigo}';
            // `puedeRegistrar` y `resolver` coinciden: lo que el botón
            // deshabilita, las reglas lo rechazan.
            if (!MaquinaJuego.puedeRegistrar(s, r)) {
              expect(
                () => jugar(s, r),
                throwsA(isA<FallaRegla>()),
                reason: contexto,
              );
              noDisponibles++;
              continue;
            }
            final Jugada j = jugar(s, r);

            // Un movimiento por corredor más el del bateador.
            expect(
              j.movimientos.length,
              s.bases.cantidad + 1,
              reason: contexto,
            );
            // Los totales salen de los movimientos.
            expect(
              j.outsGenerados,
              j.movimientos.where((m) => m.hasta == fuera).length,
              reason: contexto,
            );
            expect(
              j.carrerasAnotadas,
              j.movimientos.where((m) => m.hasta == home).length,
              reason: contexto,
            );

            final SituacionJuego despues = MaquinaJuego.aplicar(s, j);
            expect(despues.turnosAlBat, s.turnosAlBat + 1, reason: contexto);
            expect(
              despues.carrerasNosotros,
              s.carrerasNosotros + j.carrerasAnotadas,
              reason: contexto,
            );
            if (s.outs + j.outsGenerados < 3) {
              // Todo jugador está en base, anotó o salió: ninguno desaparece.
              expect(
                despues.bases.cantidad + j.carrerasAnotadas + j.outsGenerados,
                s.bases.cantidad + 1,
                reason: contexto,
              );
              expect(despues.entrada, s.entrada, reason: contexto);
              expect(despues.outs, s.outs + j.outsGenerados, reason: contexto);
            } else {
              expect(despues.bases.estaVacia, isTrue, reason: contexto);
              expect(despues.outs, 0, reason: contexto);
              expect(despues.entrada, s.entrada + 1, reason: contexto);
            }
            comprobadas++;
          }
        }
      }
      expect(comprobadas, 245);
      expect(noDisponibles, 19);
    });
  });

  group('correcciones manuales', () {
    test('doble play: bateador y corredor de 1B salen (0 outs → 2 outs)', () {
      final SituacionJuego s = sit(primera: true);
      final Jugada j = jugar(
        s,
        TipoResultado.out,
        correccion: <MovimientoCorredor>[
          mov('r1', b1, fuera),
          mov('bat', bateo, fuera),
        ],
      );
      expect(j.outsGenerados, 2);
      expect(j.carrerasImpulsadas, 0);
      final SituacionJuego despues = MaquinaJuego.aplicar(s, j);
      expect(despues.outs, 2);
      expect(despues.bases.estaVacia, isTrue);
      expect(despues.entrada, 1);
    });

    test('doble play con 1 out: llega al tercer out y termina la mitad', () {
      final SituacionJuego s = sit(outs: 1, primera: true);
      final Jugada j = jugar(
        s,
        TipoResultado.out,
        correccion: <MovimientoCorredor>[
          mov('r1', b1, fuera),
          mov('bat', bateo, fuera),
        ],
      );
      expect(
        MaquinaJuego.aplicar(s, j),
        const SituacionJuego(entrada: 2, turnosAlBat: 1),
      );
    });

    test('sencillo con corredor en 2B que se queda en 3B: no anota', () {
      final SituacionJuego s = sit(segunda: true);
      final Jugada j = jugar(
        s,
        TipoResultado.sencillo,
        correccion: <MovimientoCorredor>[
          mov('r2', b2, b3),
          mov('bat', bateo, b1),
        ],
      );
      expect(j.carrerasAnotadas, 0);
      expect(
        MaquinaJuego.aplicar(s, j).bases,
        const Bases(primera: 'bat', tercera: 'r2'),
      );
    });

    test(
      'tercer out de un corredor: las carreras anteriores de la jugada cuentan',
      () {
        // 2 outs, corredores en 2B y 3B, sencillo. Anota el de 3B y el de 2B es
        // puesto out: tercer out del corredor, no del bateador.
        final SituacionJuego s = sit(
          outs: 2,
          segunda: true,
          tercera: true,
          carreras: 1,
        );
        final Jugada j = jugar(
          s,
          TipoResultado.sencillo,
          correccion: <MovimientoCorredor>[
            mov('r3', b3, home),
            mov('r2', b2, fuera),
            mov('bat', bateo, b1),
          ],
        );
        final SituacionJuego despues = MaquinaJuego.aplicar(s, j);
        expect(despues.carrerasNosotros, 2);
        expect(despues.entrada, 2);
        expect(despues.bases.estaVacia, isTrue);
      },
    );

    group('rechaza lo imposible', () {
      void rechaza(
        String porque,
        SituacionJuego s,
        TipoResultado r,
        List<MovimientoCorredor> correccion,
      ) {
        test(porque, () {
          expect(
            () => jugar(s, r, correccion: correccion),
            throwsA(isA<FallaRegla>()),
          );
        });
      }

      rechaza(
        'dos corredores en la misma base',
        sit(primera: true),
        TipoResultado.sencillo,
        <MovimientoCorredor>[mov('r1', b1, b1), mov('bat', bateo, b1)],
      );
      rechaza(
        'falta el movimiento de un corredor',
        sit(primera: true),
        TipoResultado.sencillo,
        <MovimientoCorredor>[mov('bat', bateo, b1)],
      );
      rechaza(
        'movimiento de un corredor que no está en base',
        sit(),
        TipoResultado.sencillo,
        <MovimientoCorredor>[mov('fantasma', b1, b2), mov('bat', bateo, b1)],
      );
      rechaza(
        'el movimiento es de otro jugador y no del que está en la base',
        sit(primera: true),
        TipoResultado.sencillo,
        <MovimientoCorredor>[mov('otro', b1, b2), mov('bat', bateo, b1)],
      );
      rechaza(
        'un corredor retrocede',
        sit(tercera: true),
        TipoResultado.sencillo,
        <MovimientoCorredor>[mov('r3', b3, b2), mov('bat', bateo, b1)],
      );
      rechaza(
        'un corredor rebasa a otro',
        sit(primera: true, segunda: true),
        TipoResultado.sencillo,
        <MovimientoCorredor>[
          mov('r2', b2, b2),
          mov('r1', b1, b3),
          mov('bat', bateo, b1),
        ],
      );
      rechaza(
        'el bateador rebasa a un corredor que se queda',
        sit(primera: true),
        TipoResultado.homerun,
        <MovimientoCorredor>[mov('r1', b1, b1), mov('bat', bateo, home)],
      );
      rechaza(
        'se cambia el destino del bateador',
        sit(),
        TipoResultado.sencillo,
        <MovimientoCorredor>[mov('bat', bateo, b2)],
      );
      rechaza(
        'el bateador no tiene movimiento',
        sit(primera: true),
        TipoResultado.sencillo,
        <MovimientoCorredor>[mov('r1', b1, b2)],
      );
      rechaza(
        'un corredor vuelve al cajón de bateo',
        sit(primera: true),
        TipoResultado.sencillo,
        <MovimientoCorredor>[mov('r1', b1, bateo), mov('bat', bateo, b1)],
      );
      rechaza(
        'más de tres outs en la mitad',
        sit(outs: 2, primera: true),
        TipoResultado.out,
        <MovimientoCorredor>[mov('r1', b1, fuera), mov('bat', bateo, fuera)],
      );
      rechaza(
        'carrera en la jugada en que el bateador hace el tercer out',
        sit(outs: 2, tercera: true),
        TipoResultado.out,
        <MovimientoCorredor>[mov('r3', b3, home), mov('bat', bateo, fuera)],
      );
    });
  });

  group('situación derivada de los eventos', () {
    // Orden: p1..p9. Cada jugada está calculada a mano (ver comentarios).
    final List<Turno> secuencia = <Turno>[
      ('p1', TipoResultado.sencillo), //  1: 1B p1
      ('p2', TipoResultado.basePorBolas), //  2: p1→2B, 1B p2
      ('p3', TipoResultado.doble), //  3: p1 anota (1), p2→3B, p3 2B
      ('p4', TipoResultado.ponche), //  4: 1 out
      ('p5', TipoResultado.out), //  5: 2 outs
      ('p6', TipoResultado.sencillo), //  6: p2 anota (2), p3→3B, p6 1B
      ('p7', TipoResultado.ponche), //  7: 3.er out → entrada 2
      ('p8', TipoResultado.homerun), //  8: anota p8 (3)
      ('p9', TipoResultado.error), //  9: p9 en 1B
      ('p1', TipoResultado.doble), // 10: p9→3B, p1 2B
      ('p2', TipoResultado.basePorBolas), // 11: p2 1B (no forzados)
      ('p3', TipoResultado.basePorBolas), // 12: bases llenas, anota p9 (4)
    ];
    late Simulacion sim;

    setUp(() => sim = simular(secuencia));

    test('situaciones intermedias calculadas a mano', () {
      expect(sim.situaciones[0], const SituacionJuego());
      expect(
        sim.situaciones[3],
        const SituacionJuego(
          bases: Bases(segunda: 'p3', tercera: 'p2'),
          turnosAlBat: 3,
          carrerasNosotros: 1,
        ),
      );
      expect(
        sim.situaciones[5],
        const SituacionJuego(
          outs: 2,
          bases: Bases(segunda: 'p3', tercera: 'p2'),
          turnosAlBat: 5,
          carrerasNosotros: 1,
        ),
      );
      // Tras el sencillo de p6: p2 anota, p3 pasa a 3B, p6 queda en 1B.
      expect(
        sim.situaciones[6],
        const SituacionJuego(
          outs: 2,
          bases: Bases(primera: 'p6', tercera: 'p3'),
          turnosAlBat: 6,
          carrerasNosotros: 2,
        ),
      );
      // Tercer out: sube la entrada y se limpia todo.
      expect(
        sim.situaciones[7],
        const SituacionJuego(entrada: 2, turnosAlBat: 7, carrerasNosotros: 2),
      );
      // Al final: bases llenas con p3 en 1B, p2 en 2B y p1 en 3B.
      expect(
        sim.situaciones[12],
        const SituacionJuego(
          entrada: 2,
          bases: Bases(primera: 'p3', segunda: 'p2', tercera: 'p1'),
          turnosAlBat: 12,
          carrerasNosotros: 4,
        ),
      );
    });

    test('derivar da la misma situación que jugar paso a paso', () {
      for (int k = 0; k <= secuencia.length; k++) {
        expect(
          MaquinaJuego.derivar(sim.eventos.take(k)),
          sim.situaciones[k],
          reason: 'después de $k jugadas',
        );
      }
    });

    test(
      'deshacer: quitar el último evento devuelve la situación anterior',
      () {
        for (int k = 1; k <= secuencia.length; k++) {
          final List<EventoTurno> vigentes = sim.eventos.take(k).toList()
            ..removeLast();
          expect(
            MaquinaJuego.derivar(vigentes),
            sim.situaciones[k - 1],
            reason: 'al deshacer la jugada $k',
          );
        }
      },
    );

    test(
      'deshacer en medio de la secuencia y seguir jugando es consistente',
      () {
        // Se deshacen las jugadas 12 y 11 y se repite con otro resultado.
        final List<EventoTurno> hasta10 = sim.eventos.take(10).toList();
        final SituacionJuego tras10 = MaquinaJuego.derivar(hasta10);
        expect(tras10, sim.situaciones[10]);

        // p2 batea sencillo: anota p9 (en 3B), p1 pasa a 3B, p2 en 1B.
        final Jugada otra = MaquinaJuego.resolver(
          tras10,
          TipoResultado.sencillo,
          'p2',
        );
        final SituacionJuego tras11 = MaquinaJuego.aplicar(tras10, otra);
        expect(
          tras11,
          const SituacionJuego(
            entrada: 2,
            bases: Bases(primera: 'p2', tercera: 'p1'),
            turnosAlBat: 11,
            carrerasNosotros: 4,
          ),
        );
      },
    );

    test('derivar no depende del orden en que lleguen los eventos', () {
      expect(MaquinaJuego.derivar(sim.eventos.reversed), sim.situaciones.last);
    });

    test('el próximo bateador sigue el orden y da la vuelta', () {
      final List<String> orden = <String>[for (int i = 1; i <= 9; i++) 'p$i'];
      expect(sim.situaciones[0].proximoBateador(orden), 'p1');
      expect(sim.situaciones[7].proximoBateador(orden), 'p8');
      expect(sim.situaciones[9].proximoBateador(orden), 'p1'); // dio la vuelta
      expect(sim.situaciones[12].proximoBateador(orden), 'p4');
      expect(
        () => sim.situaciones[0].proximoBateador(<String>[]),
        throwsArgumentError,
      );
    });

    test('un evento que no encaja con la situación se rechaza', () {
      final EventoTurno primero = sim.eventos.first;
      final EventoTurno otraEntrada = EventoTurno(
        id: primero.id,
        secuencia: primero.secuencia,
        marcaTiempo: primero.marcaTiempo,
        juegoId: primero.juegoId,
        jugadorId: primero.jugadorId,
        resultado: primero.resultado,
        entrada: 5,
        mitad: primero.mitad,
        outsAntes: primero.outsAntes,
        outsGenerados: primero.outsGenerados,
        carrerasAnotadas: primero.carrerasAnotadas,
        carrerasImpulsadas: primero.carrerasImpulsadas,
        movimientos: primero.movimientos,
      );
      expect(
        () => MaquinaJuego.derivar(<EventoTurno>[otraEntrada]),
        throwsA(isA<FallaRegla>()),
      );
    });

    test(
      'un evento con totales que no coinciden con sus movimientos se rechaza',
      () {
        final EventoTurno primero = sim.eventos.first;
        final EventoTurno conCarrera = EventoTurno(
          id: primero.id,
          secuencia: primero.secuencia,
          marcaTiempo: primero.marcaTiempo,
          juegoId: primero.juegoId,
          jugadorId: primero.jugadorId,
          resultado: primero.resultado,
          entrada: primero.entrada,
          mitad: primero.mitad,
          outsAntes: primero.outsAntes,
          outsGenerados: primero.outsGenerados,
          carrerasAnotadas: 1, // el sencillo no anota
          carrerasImpulsadas: primero.carrerasImpulsadas,
          movimientos: primero.movimientos,
        );
        expect(
          () => MaquinaJuego.derivar(<EventoTurno>[conCarrera]),
          throwsA(isA<FallaRegla>()),
        );
      },
    );

    test('construirEvento conserva el contexto de la jugada', () {
      final SituacionJuego s = sit(outs: 1, segunda: true, entrada: 3);
      final Jugada j = jugar(s, TipoResultado.sencillo);
      final NuevoEventoTurno e = MaquinaJuego.construirEvento(
        juegoId: 'juego-1',
        mitad: Mitad.baja,
        situacion: s,
        jugada: j,
      );
      expect(e.juegoId, 'juego-1');
      expect(e.jugadorId, 'bat');
      expect(e.entrada, 3);
      expect(e.mitad, Mitad.baja);
      expect(e.outsAntes, 1);
      expect(e.outsGenerados, 0);
      expect(e.carrerasAnotadas, 0);
      expect(e.movimientos, j.movimientos);
    });
  });

  group('marcador', () {
    test('suma las carreras por entrada de los dos equipos', () {
      // Del juego simulado: entrada 1 → 2 carreras (jugadas 3 y 6);
      // entrada 2 → 2 carreras (jugadas 8 y 12).
      final Simulacion sim = simular(<Turno>[
        ('p1', TipoResultado.sencillo),
        ('p2', TipoResultado.basePorBolas),
        ('p3', TipoResultado.doble),
        ('p4', TipoResultado.ponche),
        ('p5', TipoResultado.out),
        ('p6', TipoResultado.sencillo),
        ('p7', TipoResultado.ponche),
        ('p8', TipoResultado.homerun),
        ('p9', TipoResultado.error),
        ('p1', TipoResultado.doble),
        ('p2', TipoResultado.basePorBolas),
        ('p3', TipoResultado.basePorBolas),
      ]);
      final Marcador m = Marcador.de(sim.eventos, const <CarreraRival>[
        CarreraRival(juegoId: 'juego', entrada: 1, carreras: 3),
        CarreraRival(juegoId: 'juego', entrada: 2, carreras: 0),
        CarreraRival(juegoId: 'juego', entrada: 3, carreras: 1),
      ]);
      expect(m.nosotros, 4);
      expect(m.nosotrosPorEntrada, <int, int>{1: 2, 2: 2});
      expect(m.rival, 4);
      expect(m.rivalPorEntrada, <int, int>{1: 3, 3: 1});
    });

    test('sin eventos ni carreras el marcador es 0 a 0', () {
      final Marcador m = Marcador.de(<EventoTurno>[], <CarreraRival>[]);
      expect(m.nosotros, 0);
      expect(m.rival, 0);
      expect(m.nosotrosPorEntrada, isEmpty);
    });

    test('deshacer cambia el marcador porque se deriva de los eventos', () {
      final Simulacion sim = simular(<Turno>[
        ('p1', TipoResultado.homerun),
        ('p2', TipoResultado.homerun),
      ]);
      expect(Marcador.de(sim.eventos, <CarreraRival>[]).nosotros, 2);
      expect(Marcador.de(sim.eventos.take(1), <CarreraRival>[]).nosotros, 1);
    });
  });

  group('de la jugada a las estadísticas', () {
    test('los eventos simulados producen los promedios calculados a mano', () {
      final Simulacion sim = simular(<Turno>[
        ('p1', TipoResultado.sencillo),
        ('p2', TipoResultado.basePorBolas),
        ('p3', TipoResultado.doble),
        ('p4', TipoResultado.ponche),
        ('p5', TipoResultado.out),
        ('p6', TipoResultado.sencillo),
        ('p7', TipoResultado.ponche),
        ('p8', TipoResultado.homerun),
        ('p9', TipoResultado.error),
        ('p1', TipoResultado.doble),
        ('p2', TipoResultado.basePorBolas),
        ('p3', TipoResultado.basePorBolas),
      ]);
      final Map<String, EstadisticasResumen> r = const CalculadoraEstadisticas()
          .porJugador(sim.eventos);

      // p1: 1B y 2B → AB 2, H 2, TB 3. AVG 1.000, OBP 1.000, SLG 1.500, OPS 2.500.
      expect(formatearPromedio(r['p1']!.avg), '1.000');
      expect(formatearPromedio(r['p1']!.slg), '1.500');
      expect(formatearPromedio(r['p1']!.ops), '2.500');

      // p2: dos bases por bolas → AB 0. Solo OBP existe (1.000).
      expect(r['p2']!.alBat, 0);
      expect(r['p2']!.avg, isNull);
      expect(formatearPromedio(r['p2']!.obp), '1.000');

      // p3: 2B y BB (con bases llenas) → AB 1, H 1, BB 1, TB 2.
      // AVG 1.000, OBP (1+1)/(1+1) = 1.000, SLG 2.000, OPS 3.000.
      expect(formatearPromedio(r['p3']!.avg), '1.000');
      expect(formatearPromedio(r['p3']!.slg), '2.000');
      expect(formatearPromedio(r['p3']!.ops), '3.000');
      // Impulsadas: el doble de la jugada 3 empujó a p1 (1) y la BB con bases
      // llenas de la jugada 12 empujó a p9 (1) → 2.
      expect(r['p3']!.carrerasImpulsadas, 2);

      // p8: un jonrón sin nadie en base → 1 impulsada (él mismo).
      expect(r['p8']!.carrerasImpulsadas, 1);
      // p9: error → turno oficial sin hit, sin impulsada.
      expect(formatearPromedio(r['p9']!.avg), '.000');
      expect(r['p9']!.carrerasImpulsadas, 0);
    });
  });

  group('bateador golpeado (HBP)', () {
    test('con bases vacías llega a primera, sin out ni carrera', () {
      final Jugada j = jugar(sit(), TipoResultado.bateadorGolpeado);
      expect(destinos(j), <String, String>{'bat': 'BATEO>B1'});
      expect(j.outsGenerados, 0);
      expect(j.carrerasAnotadas, 0);
      expect(j.carrerasImpulsadas, 0);
    });

    test('solo avanzan los corredores forzados, como en la base por bolas', () {
      expect(
        destinos(jugar(sit(segunda: true), TipoResultado.bateadorGolpeado)),
        <String, String>{'r2': 'B2>B2', 'bat': 'BATEO>B1'},
      );
      expect(
        destinos(jugar(sit(primera: true), TipoResultado.bateadorGolpeado)),
        <String, String>{'r1': 'B1>B2', 'bat': 'BATEO>B1'},
      );
    });

    test('con bases llenas empuja una carrera y se impulsa', () {
      final Jugada j = jugar(
        sit(primera: true, segunda: true, tercera: true),
        TipoResultado.bateadorGolpeado,
      );
      expect(destinos(j), <String, String>{
        'r3': 'B3>HOME',
        'r2': 'B2>B3',
        'r1': 'B1>B2',
        'bat': 'BATEO>B1',
      });
      expect(j.carrerasAnotadas, 1);
      expect(j.carrerasImpulsadas, 1);
    });
  });

  group('elevado de sacrificio (SF)', () {
    test('anota el corredor de tercera, el bateador es out y se impulsa', () {
      final SituacionJuego s = sit(tercera: true, carreras: 2);
      final Jugada j = jugar(s, TipoResultado.elevadoSacrificio);
      expect(destinos(j), <String, String>{
        'r3': 'B3>HOME',
        'bat': 'BATEO>OUT',
      });
      expect(j.outsGenerados, 1);
      expect(j.carrerasAnotadas, 1);
      expect(j.carrerasImpulsadas, 1);

      final SituacionJuego despues = MaquinaJuego.aplicar(s, j);
      expect(despues.outs, 1);
      expect(despues.bases.estaVacia, isTrue);
      expect(despues.carrerasNosotros, 3);
    });

    test('los demás corredores se quedan donde estaban', () {
      final SituacionJuego s = sit(outs: 1, segunda: true, tercera: true);
      final Jugada j = jugar(s, TipoResultado.elevadoSacrificio);
      expect(destinos(j), <String, String>{
        'r3': 'B3>HOME',
        'r2': 'B2>B2',
        'bat': 'BATEO>OUT',
      });
      final SituacionJuego despues = MaquinaJuego.aplicar(s, j);
      expect(despues.outs, 2);
      expect(despues.bases, const Bases(segunda: 'r2'));
    });

    test('sin corredor en tercera no existe', () {
      for (final SituacionJuego s in <SituacionJuego>[
        sit(),
        sit(primera: true),
        sit(primera: true, segunda: true),
      ]) {
        expect(
          () => jugar(s, TipoResultado.elevadoSacrificio),
          throwsA(isA<FallaRegla>()),
          reason: '$s',
        );
      }
    });

    test('con dos outs no existe: sería el tercer out', () {
      expect(
        () =>
            jugar(sit(outs: 2, tercera: true), TipoResultado.elevadoSacrificio),
        throwsA(isA<FallaRegla>()),
      );
    });

    test('una corrección que deja sin anotar a todos se rechaza', () {
      expect(
        () => jugar(
          sit(tercera: true),
          TipoResultado.elevadoSacrificio,
          correccion: <MovimientoCorredor>[
            mov('r3', b3, b3),
            mov('bat', bateo, fuera),
          ],
        ),
        throwsA(isA<FallaRegla>()),
      );
    });

    test(
      'una corrección puede mover a otro corredor mientras anote alguien',
      () {
        final Jugada j = jugar(
          sit(segunda: true, tercera: true),
          TipoResultado.elevadoSacrificio,
          correccion: <MovimientoCorredor>[
            mov('r3', b3, home),
            mov('r2', b2, b3),
            mov('bat', bateo, fuera),
          ],
        );
        expect(j.carrerasAnotadas, 1);
        expect(j.carrerasImpulsadas, 1);
        expect(
          MaquinaJuego.aplicar(sit(segunda: true, tercera: true), j).bases,
          const Bases(tercera: 'r2'),
        );
      },
    );
  });

  group('jugada de selección (FC)', () {
    test(
      'con un corredor en primera: sale el corredor y el bateador llega',
      () {
        final SituacionJuego s = sit(primera: true);
        final Jugada j = jugar(s, TipoResultado.jugadaSeleccion);
        expect(destinos(j), <String, String>{
          'r1': 'B1>OUT',
          'bat': 'BATEO>B1',
        });
        expect(j.outsGenerados, 1);
        expect(j.carrerasAnotadas, 0);
        expect(j.carrerasImpulsadas, 0);

        final SituacionJuego despues = MaquinaJuego.aplicar(s, j);
        expect(despues.outs, 1);
        expect(despues.bases, const Bases(primera: 'bat'));
      },
    );

    test(
      'con bases llenas sale el de tercera y los demás avanzan una base',
      () {
        final Jugada j = jugar(
          sit(primera: true, segunda: true, tercera: true),
          TipoResultado.jugadaSeleccion,
        );
        expect(destinos(j), <String, String>{
          'r3': 'B3>OUT',
          'r2': 'B2>B3',
          'r1': 'B1>B2',
          'bat': 'BATEO>B1',
        });
        expect(j.carrerasAnotadas, 0);
      },
    );

    test('solo avanzan los forzados por el bateador', () {
      // Solo en tercera: nadie lo fuerza, la defensa lo saca en home.
      expect(
        destinos(jugar(sit(tercera: true), TipoResultado.jugadaSeleccion)),
        <String, String>{'r3': 'B3>OUT', 'bat': 'BATEO>B1'},
      );
      // En 2.ª y 3.ª con primera libre: sale el de tercera, el de segunda se queda.
      expect(
        destinos(
          jugar(
            sit(segunda: true, tercera: true),
            TipoResultado.jugadaSeleccion,
          ),
        ),
        <String, String>{'r3': 'B3>OUT', 'r2': 'B2>B2', 'bat': 'BATEO>B1'},
      );
      // En 1.ª y 3.ª: sale el de tercera; el de primera lo fuerza el bateador.
      expect(
        destinos(
          jugar(
            sit(primera: true, tercera: true),
            TipoResultado.jugadaSeleccion,
          ),
        ),
        <String, String>{'r3': 'B3>OUT', 'r1': 'B1>B2', 'bat': 'BATEO>B1'},
      );
    });

    test(
      'con dos outs el out de la selección es el tercero y termina la mitad',
      () {
        final SituacionJuego s = sit(outs: 2, primera: true, entrada: 3);
        final SituacionJuego despues = MaquinaJuego.aplicar(
          s,
          jugar(s, TipoResultado.jugadaSeleccion),
        );
        expect(despues.entrada, 4);
        expect(despues.outs, 0);
        expect(despues.bases.estaVacia, isTrue);
      },
    );

    test('sin corredores en base no existe', () {
      expect(
        () => jugar(sit(), TipoResultado.jugadaSeleccion),
        throwsA(isA<FallaRegla>()),
      );
    });

    test('si la defensa no sacó a nadie, la corrección deja 0 outs', () {
      final Jugada j = jugar(
        sit(primera: true),
        TipoResultado.jugadaSeleccion,
        correccion: <MovimientoCorredor>[
          mov('r1', b1, b2),
          mov('bat', bateo, b1),
        ],
      );
      expect(j.outsGenerados, 0);
    });

    test('anota el de tercera mientras sale otro: se impulsa la carrera', () {
      final Jugada j = jugar(
        sit(primera: true, tercera: true),
        TipoResultado.jugadaSeleccion,
        correccion: <MovimientoCorredor>[
          mov('r3', b3, home),
          mov('r1', b1, fuera),
          mov('bat', bateo, b1),
        ],
      );
      expect(j.carrerasAnotadas, 1);
      expect(j.outsGenerados, 1);
      expect(j.carrerasImpulsadas, 1);
    });

    test('si hace el tercer out no cuenta la carrera (out forzado)', () {
      expect(
        () => jugar(
          sit(outs: 2, primera: true, tercera: true),
          TipoResultado.jugadaSeleccion,
          correccion: <MovimientoCorredor>[
            mov('r3', b3, home),
            mov('r1', b1, fuera),
            mov('bat', bateo, b1),
          ],
        ),
        throwsA(isA<FallaRegla>()),
      );
    });

    test('el bateador siempre llega a primera: no se puede cambiar', () {
      expect(
        () => jugar(
          sit(primera: true),
          TipoResultado.jugadaSeleccion,
          correccion: <MovimientoCorredor>[
            mov('r1', b1, b2),
            mov('bat', bateo, fuera),
          ],
        ),
        throwsA(isA<FallaRegla>()),
      );
    });
  });

  group('disponibilidad de los resultados', () {
    test('los ocho del diseño y HBP siempre se pueden anotar', () {
      for (final TipoResultado r in TipoResultado.values) {
        if (r == TipoResultado.elevadoSacrificio ||
            r == TipoResultado.jugadaSeleccion) {
          continue;
        }
        expect(
          MaquinaJuego.puedeRegistrar(sit(outs: 2), r),
          isTrue,
          reason: r.codigo,
        );
      }
    });

    test('SF pide un corredor en tercera y menos de dos outs', () {
      const TipoResultado sf = TipoResultado.elevadoSacrificio;
      expect(MaquinaJuego.puedeRegistrar(sit(tercera: true), sf), isTrue);
      expect(
        MaquinaJuego.puedeRegistrar(sit(outs: 1, tercera: true), sf),
        isTrue,
      );
      expect(
        MaquinaJuego.puedeRegistrar(sit(outs: 2, tercera: true), sf),
        isFalse,
      );
      expect(MaquinaJuego.puedeRegistrar(sit(segunda: true), sf), isFalse);
      expect(MaquinaJuego.puedeRegistrar(sit(), sf), isFalse);
    });

    test('FC pide al menos un corredor en base', () {
      const TipoResultado fc = TipoResultado.jugadaSeleccion;
      expect(MaquinaJuego.puedeRegistrar(sit(), fc), isFalse);
      expect(MaquinaJuego.puedeRegistrar(sit(primera: true), fc), isTrue);
      expect(
        MaquinaJuego.puedeRegistrar(sit(outs: 2, tercera: true), fc),
        isTrue,
      );
    });
  });

  group('eventos guardados con los resultados nuevos', () {
    test('una secuencia con HBP, SF y FC se deriva igual paso a paso', () {
      final List<Turno> secuencia = <Turno>[
        ('a', TipoResultado.triple), //  a en 3B
        ('b', TipoResultado.elevadoSacrificio), //  a anota; b out (1 out)
        ('c', TipoResultado.sencillo), //  c en 1B
        ('d', TipoResultado.bateadorGolpeado), //  c a 2B, d en 1B
        (
          'e',
          TipoResultado.jugadaSeleccion,
        ), //  sale c; d a 2B; e en 1B (2 outs)
      ];
      final Simulacion sim = simular(secuencia);

      expect(
        sim.situaciones.last,
        const SituacionJuego(
          outs: 2,
          bases: Bases(primera: 'e', segunda: 'd'),
          turnosAlBat: 5,
          carrerasNosotros: 1,
        ),
      );
      for (int k = 0; k <= secuencia.length; k++) {
        expect(
          MaquinaJuego.derivar(sim.eventos.take(k)),
          sim.situaciones[k],
          reason: 'después de $k jugadas',
        );
      }
    });

    test('un elevado guardado sin carrera se rechaza al releerlo', () {
      final EventoTurno malo = comoEvento(
        const NuevoEventoTurno(
          juegoId: 'juego',
          jugadorId: 'bat',
          resultado: TipoResultado.elevadoSacrificio,
          entrada: 1,
          mitad: Mitad.alta,
          outsAntes: 0,
          outsGenerados: 1,
          carrerasAnotadas: 0,
          carrerasImpulsadas: 0,
          movimientos: <MovimientoCorredor>[
            MovimientoCorredor(jugadorId: 'bat', desde: bateo, hasta: fuera),
          ],
        ),
        1,
      );
      expect(
        () => MaquinaJuego.derivar(<EventoTurno>[malo]),
        throwsA(isA<FallaRegla>()),
      );
    });
  });
}
