import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/core/errors/falla.dart';
import 'package:lineupiq/features/captura/domain/jugada.dart';
import 'package:lineupiq/features/captura/domain/maquina_juego.dart';
import 'package:lineupiq/features/captura/domain/situacion_juego.dart';
import 'package:lineupiq/features/estadisticas/domain/estadisticas_resumen.dart';

import '../../../support/eventos.dart';

const UbicacionCorredor b1 = UbicacionCorredor.primera;
const UbicacionCorredor b2 = UbicacionCorredor.segunda;
const UbicacionCorredor b3 = UbicacionCorredor.tercera;

/// Situación con corredores r1, r2 y r3 según su base.
SituacionJuego sit({
  int outs = 0,
  bool primera = false,
  bool segunda = false,
  bool tercera = false,
  int turnos = 4,
  int carreras = 0,
}) => SituacionJuego(
  outs: outs,
  bases: Bases(
    primera: primera ? 'r1' : null,
    segunda: segunda ? 'r2' : null,
    tercera: tercera ? 'r3' : null,
  ),
  turnosAlBat: turnos,
  carrerasNosotros: carreras,
);

List<String> quienes(SituacionJuego s) => <String>[
  for (final (UbicacionCorredor _, String id)
      in MaquinaJuego.corredoresQueRoban(s))
    id,
];

void main() {
  group('quién puede intentar robar', () {
    test('sin corredores, nadie', () {
      expect(quienes(sit()), isEmpty);
    });

    test('un corredor en primera puede robar segunda', () {
      expect(quienes(sit(primera: true)), <String>['r1']);
    });

    test(
      'con la base siguiente ocupada no puede: roba primero el de adelante',
      () {
        expect(quienes(sit(primera: true, segunda: true)), <String>['r2']);
        expect(
          quienes(sit(primera: true, segunda: true, tercera: true)),
          <String>['r3'],
        );
      },
    );

    test('desde tercera se roba home', () {
      expect(quienes(sit(tercera: true)), <String>['r3']);
    });
  });

  group('robo de base', () {
    test('llega a la siguiente base sin tocar el orden al bat ni los outs', () {
      final SituacionJuego antes = sit(primera: true, tercera: true);

      final Jugada j = MaquinaJuego.resolverRobo(
        antes,
        TipoResultado.roboDeBase,
        'r1',
      );
      final SituacionJuego despues = MaquinaJuego.aplicar(antes, j);

      expect(j.outsGenerados, 0);
      expect(j.carrerasAnotadas, 0);
      expect(j.carrerasImpulsadas, 0);
      expect(despues.bases, const Bases(segunda: 'r1', tercera: 'r3'));
      expect(despues.outs, 0);
      expect(despues.turnosAlBat, antes.turnosAlBat); // no es turno al bat
    });

    test('robar home anota la carrera, que no es impulsada', () {
      final SituacionJuego antes = sit(tercera: true, carreras: 2);

      final Jugada j = MaquinaJuego.resolverRobo(
        antes,
        TipoResultado.roboDeBase,
        'r3',
      );
      final SituacionJuego despues = MaquinaJuego.aplicar(antes, j);

      expect(j.carrerasAnotadas, 1);
      expect(j.carrerasImpulsadas, 0);
      expect(despues.carrerasNosotros, 3);
      expect(despues.bases.estaVacia, isTrue);
    });

    test(
      'no se puede robar sin estar en base ni con la base siguiente ocupada',
      () {
        expect(
          () =>
              MaquinaJuego.resolverRobo(sit(), TipoResultado.roboDeBase, 'r1'),
          throwsA(isA<FallaRegla>()),
        );
        expect(
          () => MaquinaJuego.resolverRobo(
            sit(primera: true, segunda: true),
            TipoResultado.roboDeBase,
            'r1',
          ),
          throwsA(isA<FallaRegla>()),
        );
      },
    );

    test('un robo no se resuelve como turno al bat', () {
      expect(
        () => MaquinaJuego.resolver(sit(), TipoResultado.roboDeBase, 'p1'),
        throwsArgumentError,
      );
    });
  });

  group('out al intentar robar', () {
    test('el corredor es out y los demás se quedan', () {
      final SituacionJuego antes = sit(primera: true, tercera: true, outs: 1);

      final Jugada j = MaquinaJuego.resolverRobo(
        antes,
        TipoResultado.atrapadoRobando,
        'r1',
      );
      final SituacionJuego despues = MaquinaJuego.aplicar(antes, j);

      expect(j.outsGenerados, 1);
      expect(despues.outs, 2);
      expect(despues.bases, const Bases(tercera: 'r3'));
      expect(despues.turnosAlBat, antes.turnosAlBat);
    });

    test(
      'con el tercer out cierra la mitad y el bateador abre la siguiente',
      () {
        final SituacionJuego antes = sit(primera: true, outs: 2);

        final SituacionJuego despues = MaquinaJuego.aplicar(
          antes,
          MaquinaJuego.resolverRobo(antes, TipoResultado.atrapadoRobando, 'r1'),
        );

        expect(despues.entrada, 2);
        expect(despues.outs, 0);
        expect(despues.bases.estaVacia, isTrue);
        expect(despues.turnosAlBat, antes.turnosAlBat); // no completó su turno
      },
    );
  });

  group('eventos guardados', () {
    // p1 sencillo, p1 roba segunda, p1 roba tercera.
    List<EventoTurno> secuencia() {
      SituacionJuego s = const SituacionJuego();
      final List<EventoTurno> eventos = <EventoTurno>[];
      void jugar(Jugada j) {
        eventos.add(
          comoEvento(
            MaquinaJuego.construirEvento(
              juegoId: 'juego',
              mitad: Mitad.alta,
              situacion: s,
              jugada: j,
            ),
            eventos.length + 1,
          ),
        );
        s = MaquinaJuego.aplicar(s, j);
      }

      jugar(MaquinaJuego.resolver(s, TipoResultado.sencillo, 'p1'));
      jugar(MaquinaJuego.resolverRobo(s, TipoResultado.roboDeBase, 'p1'));
      jugar(MaquinaJuego.resolverRobo(s, TipoResultado.roboDeBase, 'p1'));
      return eventos;
    }

    test('se vuelven a leer con el mismo resultado', () {
      final SituacionJuego s = MaquinaJuego.derivar(secuencia());

      expect(s.bases, const Bases(tercera: 'p1'));
      expect(s.turnosAlBat, 1); // solo el sencillo fue turno al bat
    });

    test('un robo guardado que no encaja se rechaza en vez de ocultarse', () {
      final List<EventoTurno> eventos = secuencia();
      final EventoTurno robo = eventos[1];
      final EventoTurno malo = EventoTurno(
        id: robo.id,
        secuencia: robo.secuencia,
        marcaTiempo: robo.marcaTiempo,
        juegoId: robo.juegoId,
        jugadorId: 'otro', // no es el corredor que estaba en base
        resultado: robo.resultado,
        entrada: robo.entrada,
        mitad: robo.mitad,
        outsAntes: robo.outsAntes,
        outsGenerados: robo.outsGenerados,
        carrerasAnotadas: robo.carrerasAnotadas,
        carrerasImpulsadas: robo.carrerasImpulsadas,
        movimientos: robo.movimientos,
      );

      expect(
        () => MaquinaJuego.derivar(<EventoTurno>[eventos[0], malo]),
        throwsA(isA<FallaRegla>()),
      );
    });
  });

  group('estadísticas', () {
    const CalculadoraEstadisticas calc = CalculadoraEstadisticas();

    test('los robos se cuentan aparte y no tocan turnos, AB ni AVG', () {
      final EstadisticasResumen r = calc.calcular(<EventoTurno>[
        eventoSimple(TipoResultado.sencillo, secuencia: 1),
        eventoSimple(TipoResultado.roboDeBase, secuencia: 2),
        eventoSimple(TipoResultado.roboDeBase, secuencia: 3),
        eventoSimple(TipoResultado.atrapadoRobando, secuencia: 4),
        eventoSimple(TipoResultado.out, secuencia: 5),
      ]);

      expect(r.robos, 2);
      expect(r.atrapadoRobando, 1);
      expect(r.turnos, 2);
      expect(r.alBat, 2);
      expect(r.avg, 0.5);
    });

    test('robar home cuenta como carrera anotada del corredor', () {
      final SituacionJuego antes = sit(tercera: true);
      final Jugada j = MaquinaJuego.resolverRobo(
        antes,
        TipoResultado.roboDeBase,
        'r3',
      );
      final EventoTurno e = comoEvento(
        MaquinaJuego.construirEvento(
          juegoId: 'juego',
          mitad: Mitad.alta,
          situacion: antes,
          jugada: j,
        ),
        1,
      );

      expect(calc.carrerasAnotadasPorJugador(<EventoTurno>[e]), <String, int>{
        'r3': 1,
      });
    });
  });
}
