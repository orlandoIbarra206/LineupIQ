import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/features/estadisticas/domain/estadisticas_resumen.dart';
import 'package:lineupiq/features/estadisticas/domain/formato_estadistico.dart';

import '../../../support/eventos.dart';

/// Los valores esperados están calculados a mano (comentados en cada caso).
void main() {
  const CalculadoraEstadisticas calculadora = CalculadoraEstadisticas();

  List<EventoTurno> eventos(List<TipoResultado> resultados) => <EventoTurno>[
    for (int i = 0; i < resultados.length; i++)
      eventoSimple(resultados[i], secuencia: i + 1),
  ];

  const TipoResultado s = TipoResultado.sencillo;
  const TipoResultado d = TipoResultado.doble;
  const TipoResultado t = TipoResultado.triple;
  const TipoResultado hr = TipoResultado.homerun;
  const TipoResultado bb = TipoResultado.basePorBolas;
  const TipoResultado k = TipoResultado.ponche;
  const TipoResultado o = TipoResultado.out;
  const TipoResultado e = TipoResultado.error;
  const TipoResultado hbp = TipoResultado.bateadorGolpeado;
  const TipoResultado sf = TipoResultado.elevadoSacrificio;
  const TipoResultado fc = TipoResultado.jugadaSeleccion;

  group('formatearPromedio', () {
    test('tres decimales sin cero inicial', () {
      expect(formatearPromedio(0.312), '.312');
      expect(formatearPromedio(0.25), '.250');
      expect(formatearPromedio(1 / 3), '.333');
      expect(formatearPromedio(2 / 3), '.667');
    });

    test('un valor de 1 o más conserva el entero', () {
      expect(formatearPromedio(1), '1.000');
      expect(formatearPromedio(1.142857), '1.143');
      expect(formatearPromedio(2.5), '2.500');
    });

    test('0 real se muestra .000, y sin datos se muestra —', () {
      expect(formatearPromedio(0), '.000');
      expect(formatearPromedio(null), '—');
      expect(formatearPromedio(null), isNot('.000'));
    });

    test('redondea al milésimo, también hacia arriba cerca de 1', () {
      expect(formatearPromedio(0.3125), '.313'); // 5 de 16, empate hacia arriba
      expect(formatearPromedio(0.9996), '1.000');
      expect(formatearPromedio(0.0004), '.000');
    });
  });

  group('CalculadoraEstadisticas', () {
    test('sin eventos no hay ningún promedio', () {
      final EstadisticasResumen r = calculadora.calcular(<EventoTurno>[]);
      expect(r.turnos, 0);
      expect(r.alBat, 0);
      expect(r.avg, isNull);
      expect(r.obp, isNull);
      expect(r.slg, isNull);
      expect(r.ops, isNull);
    });

    test('ejemplo completo: 1B 2B K Out BB HR Error 1B', () {
      // Turnos 8; BB 1 => AB = 7 (1B, 2B, K, Out, HR, Error, 1B).
      // H = 4 (1B, 2B, HR, 1B). TB = 1 + 2 + 4 + 1 = 8.
      // AVG = 4/7 = .571428   OBP = (4+1)/(7+1) = 5/8 = .625
      // SLG = 8/7 = 1.142857  OPS = .625 + 1.142857 = 1.767857
      final EstadisticasResumen r = calculadora.calcular(
        eventos(<TipoResultado>[s, d, k, o, bb, hr, e, s]),
      );
      expect(r.turnos, 8);
      expect(r.alBat, 7);
      expect(r.hits, 4);
      expect(r.basesTotales, 8);
      expect(formatearPromedio(r.avg), '.571');
      expect(formatearPromedio(r.obp), '.625');
      expect(formatearPromedio(r.slg), '1.143');
      expect(formatearPromedio(r.ops), '1.768');
    });

    test('un hit en cuatro turnos: .250 sin y con base por bolas', () {
      // Sin BB: AVG = OBP = SLG = 1/4 = .250, OPS = .500.
      final EstadisticasResumen sin = calculadora.calcular(
        eventos(<TipoResultado>[s, o, k, o]),
      );
      expect(formatearPromedio(sin.avg), '.250');
      expect(formatearPromedio(sin.obp), '.250');
      expect(formatearPromedio(sin.slg), '.250');
      expect(formatearPromedio(sin.ops), '.500');

      // Con una BB: AB sigue en 4. OBP = (1+1)/(4+1) = .400; OPS = .650.
      final EstadisticasResumen con = calculadora.calcular(
        eventos(<TipoResultado>[s, o, k, o, bb]),
      );
      expect(con.alBat, 4);
      expect(formatearPromedio(con.avg), '.250');
      expect(formatearPromedio(con.obp), '.400');
      expect(formatearPromedio(con.slg), '.250');
      expect(formatearPromedio(con.ops), '.650');
    });

    test('solo bases por bolas: OBP existe, AVG/SLG/OPS no', () {
      // AB = 0 => AVG y SLG sin dato. OBP = (0+2)/(0+2) = 1.000.
      final EstadisticasResumen r = calculadora.calcular(
        eventos(<TipoResultado>[bb, bb]),
      );
      expect(r.alBat, 0);
      expect(r.avg, isNull);
      expect(r.slg, isNull);
      expect(r.ops, isNull);
      expect(formatearPromedio(r.obp), '1.000');
    });

    test('0 hits en 3 turnos es .000 real, no "—"', () {
      final EstadisticasResumen r = calculadora.calcular(
        eventos(<TipoResultado>[o, k, o]),
      );
      expect(formatearPromedio(r.avg), '.000');
      expect(formatearPromedio(r.obp), '.000');
      expect(formatearPromedio(r.slg), '.000');
      expect(formatearPromedio(r.ops), '.000');
    });

    test('doble y triple pesan 2 y 3 bases', () {
      // 3B + 2B + 2B: AB 3, H 3, TB = 3 + 2 + 2 = 7.
      // AVG 3/3 = 1.000; SLG 7/3 = 2.333; OBP 1.000; OPS 3.333.
      final EstadisticasResumen r = calculadora.calcular(
        eventos(<TipoResultado>[t, d, d]),
      );
      expect(r.basesTotales, 7);
      expect(formatearPromedio(r.avg), '1.000');
      expect(formatearPromedio(r.slg), '2.333');
      expect(formatearPromedio(r.ops), '3.333');
    });

    test('el error es turno oficial sin hit', () {
      final EstadisticasResumen r = calculadora.calcular(
        eventos(<TipoResultado>[e, e]),
      );
      expect(r.errores, 2);
      expect(r.alBat, 2);
      expect(r.hits, 0);
      expect(formatearPromedio(r.avg), '.000');
    });

    test('el bateador golpeado no es turno al bat y sí cuenta para OBP', () {
      // 1B, Out, K, Out y un HBP: AB = 4, H = 1. AVG = 1/4 = .250.
      // OBP = (1+0+1)/(4+0+1+0) = 2/5 = .400. SLG = 1/4 = .250. OPS = .650.
      final EstadisticasResumen r = calculadora.calcular(
        eventos(<TipoResultado>[s, o, k, o, hbp]),
      );
      expect(r.turnos, 5);
      expect(r.golpeados, 1);
      expect(r.alBat, 4);
      expect(formatearPromedio(r.avg), '.250');
      expect(formatearPromedio(r.obp), '.400');
      expect(formatearPromedio(r.slg), '.250');
      expect(formatearPromedio(r.ops), '.650');
    });

    test('el elevado de sacrificio no es turno al bat y baja el OBP', () {
      // 1B, Out, K, Out y un SF: AB = 4, H = 1. AVG = .250.
      // OBP = 1/(4+0+0+1) = 1/5 = .200 (el SF solo entra en el divisor).
      // SLG = 1/4 = .250. OPS = .450.
      final EstadisticasResumen r = calculadora.calcular(
        eventos(<TipoResultado>[s, o, k, o, sf]),
      );
      expect(r.elevadosSacrificio, 1);
      expect(r.alBat, 4);
      expect(formatearPromedio(r.avg), '.250');
      expect(formatearPromedio(r.obp), '.200');
      expect(formatearPromedio(r.slg), '.250');
      expect(formatearPromedio(r.ops), '.450');
    });

    test(
      'quien solo tiene un sacrificio: AVG, SLG y OPS sin dato, OBP .000',
      () {
        // AB = 0, así que AVG y SLG no existen. La fórmula OBP = 0/(0+0+0+1)
        // sí tiene divisor: .000 es el valor oficial, no un dato inventado.
        final EstadisticasResumen r = calculadora.calcular(
          eventos(<TipoResultado>[sf]),
        );
        expect(r.alBat, 0);
        expect(r.avg, isNull);
        expect(r.slg, isNull);
        expect(r.ops, isNull);
        expect(formatearPromedio(r.obp), '.000');
      },
    );

    test('la jugada de selección es turno oficial sin hit', () {
      // FC, FC, 1B: AB = 3, H = 1. AVG = 1/3 = .333. OBP = 1/3 = .333.
      final EstadisticasResumen r = calculadora.calcular(
        eventos(<TipoResultado>[fc, fc, s]),
      );
      expect(r.jugadasSeleccion, 2);
      expect(r.alBat, 3);
      expect(r.hits, 1);
      expect(formatearPromedio(r.avg), '.333');
      expect(formatearPromedio(r.obp), '.333');
    });

    test('todos los resultados juntos cuadran con los turnos', () {
      // 1B, 2B, K, Out, BB, HBP, SF, FC, HR: 9 turnos.
      // AB = 9 − BB − HBP − SF = 6 (1B, 2B, K, Out, FC, HR). H = 3. TB = 7.
      // AVG = 3/6 = .500.  OBP = (3+1+1)/(6+1+1+1) = 5/9 = .556.
      // SLG = 7/6 = 1.167. OPS = .556 + 1.167 = 1.722.
      final EstadisticasResumen r = calculadora.calcular(
        eventos(<TipoResultado>[s, d, k, o, bb, hbp, sf, fc, hr]),
      );
      expect(r.turnos, 9);
      expect(r.alBat, 6);
      expect(
        r.alBat + r.basesPorBolas + r.golpeados + r.elevadosSacrificio,
        r.turnos,
      );
      expect(formatearPromedio(r.avg), '.500');
      expect(formatearPromedio(r.obp), '.556');
      expect(formatearPromedio(r.slg), '1.167');
      expect(formatearPromedio(r.ops), '1.722');
    });

    test('suma las carreras impulsadas', () {
      final EstadisticasResumen r = calculadora.calcular(<EventoTurno>[
        eventoSimple(hr, secuencia: 1, impulsadas: 2),
        eventoSimple(s, secuencia: 2, impulsadas: 1),
        eventoSimple(k, secuencia: 3),
      ]);
      expect(r.carrerasImpulsadas, 3);
    });

    test('porJugador separa los eventos de cada jugador', () {
      final Map<String, EstadisticasResumen> porJugador = calculadora
          .porJugador(<EventoTurno>[
            eventoSimple(s, jugadorId: 'ana', secuencia: 1),
            eventoSimple(o, jugadorId: 'beto', secuencia: 2),
            eventoSimple(d, jugadorId: 'ana', secuencia: 3),
          ]);
      expect(porJugador.keys, containsAll(<String>['ana', 'beto']));
      expect(porJugador['ana']!.turnos, 2);
      expect(formatearPromedio(porJugador['ana']!.avg), '1.000');
      expect(porJugador['beto']!.turnos, 1);
      expect(formatearPromedio(porJugador['beto']!.avg), '.000');
    });

    test('carrerasAnotadasPorJugador cuenta a quien llega a home', () {
      // Ana sencillo, Beto doble (Ana pasa a tercera), Carla jonrón (anotan
      // las tres), Dani ponche.
      final Simulacion juego = simular(<Turno>[
        ('ana', TipoResultado.sencillo),
        ('beto', TipoResultado.doble),
        ('carla', TipoResultado.homerun),
        ('dani', TipoResultado.ponche),
      ]);

      final Map<String, int> carreras = calculadora.carrerasAnotadasPorJugador(
        juego.eventos,
      );

      expect(carreras, <String, int>{'ana': 1, 'beto': 1, 'carla': 1});
      // Dani no anotó: no aparece (no es un 0 inventado).
      expect(carreras.containsKey('dani'), isFalse);
      // Cuadra con las carreras del marcador.
      expect(
        carreras.values.fold(0, (int a, int b) => a + b),
        juego.eventos.fold(0, (int a, EventoTurno e) => a + e.carrerasAnotadas),
      );
    });

    test('un corredor que anota en su propio turno no se cuenta dos veces', () {
      final Simulacion juego = simular(<Turno>[
        ('ana', TipoResultado.homerun),
        ('beto', TipoResultado.homerun),
      ]);

      expect(
        calculadora.carrerasAnotadasPorJugador(juego.eventos),
        <String, int>{'ana': 1, 'beto': 1},
      );
    });
  });
}
