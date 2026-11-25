import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/core/domain/reglas_modalidad.dart';
import 'package:lineupiq/core/errors/falla.dart';
import 'package:lineupiq/features/captura/domain/marcador.dart';
import 'package:lineupiq/features/captura/domain/situacion_juego.dart';
import 'package:lineupiq/features/captura/domain/vista_captura.dart';

import '../../../support/eventos.dart';

Juego juegoDe({required bool somosLocales}) => Juego(
  id: 'juego',
  equipoId: 'equipo',
  categoria: CategoriaJuego.temporada,
  tipoJuego: TipoJuego.slowpitch,
  rival: 'Rival',
  fechaHora: DateTime.utc(2026, 6, 6),
  estado: EstadoJuego.enCurso,
  somosLocales: somosLocales,
  entradasProgramadas: 7,
  bateadoresEnOrden: 9,
);

final List<String> orden = <String>[for (int i = 1; i <= 9; i++) 'p$i'];

/// Las 12 jugadas calculadas a mano en las pruebas de la máquina de juego:
/// tras la 7.ª termina la 1.ª entrada.
final List<Turno> secuencia = <Turno>[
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
];

void main() {
  VistaCaptura vista({
    int jugadas = 0,
    bool somosLocales = true,
    List<CarreraRival> rival = const <CarreraRival>[],
  }) {
    final Simulacion sim = simular(secuencia);
    return construirVista(
      juego: juegoDe(somosLocales: somosLocales),
      orden: orden,
      eventos: sim.eventos.take(jugadas).toList(),
      carrerasRival: rival,
    );
  }

  test('sin orden al bat no se puede capturar', () {
    expect(
      () => construirVista(
        juego: juegoDe(somosLocales: true),
        orden: const <String>[],
        eventos: const <EventoTurno>[],
        carrerasRival: const <CarreraRival>[],
      ),
      throwsA(isA<FallaRegla>()),
    );
  });

  group('al empezar', () {
    test('batea el primero del orden, sin marcador ni último turno', () {
      final VistaCaptura v = vista();
      expect(v.situacion, const SituacionJuego());
      expect(v.bateadorId, 'p1');
      expect(v.posicionEnOrden, 1);
      expect(v.ultimoEvento, isNull);
      expect(v.marcador.nosotros, 0);
      expect(v.marcador.rival, 0);
    });

    test('un local puede anotar carreras del rival en la 1.ª entrada', () {
      final VistaCaptura v = vista(somosLocales: true);
      expect(v.entradaRival, 1); // el rival bateó antes que nosotros
      expect(v.puedeAjustarRival, isTrue);
    });

    test('un visitante todavía no puede: el rival no ha bateado', () {
      final VistaCaptura v = vista(somosLocales: false);
      expect(v.entradaRival, 0);
      expect(v.puedeAjustarRival, isFalse);
    });
  });

  group('durante el juego', () {
    test('el bateador y su lugar siguen el orden y dan la vuelta', () {
      expect(vista(jugadas: 3).bateadorId, 'p4');
      expect(vista(jugadas: 3).posicionEnOrden, 4);
      expect(vista(jugadas: 8).bateadorId, 'p9');
      expect(vista(jugadas: 9).bateadorId, 'p1'); // dio la vuelta
      expect(vista(jugadas: 9).posicionEnOrden, 1);
    });

    test('el último turno es el de mayor secuencia', () {
      final VistaCaptura v = vista(jugadas: 5);
      expect(v.ultimoEvento?.secuencia, 5);
      expect(v.ultimoEvento?.jugadorId, 'p5');
      expect(v.eventos, hasLength(5));
    });

    test(
      'al terminar la 1.ª entrada, el rival batea en esa entrada (visitante)',
      () {
        // Tras 7 jugadas terminó nuestra mitad de la entrada 1.
        final VistaCaptura v = vista(jugadas: 7, somosLocales: false);
        expect(v.situacion.entrada, 2);
        expect(v.entradaRival, 1); // acaba de batear el rival, en la entrada 1
        expect(v.puedeAjustarRival, isTrue);
      },
    );

    test('un local, al terminar su media, ya ve la siguiente del rival', () {
      final VistaCaptura v = vista(jugadas: 7, somosLocales: true);
      expect(v.entradaRival, 2);
    });

    test(
      'las carreras del rival de la entrada actual se leen del marcador',
      () {
        final VistaCaptura v = vista(
          jugadas: 7,
          somosLocales: false,
          rival: const <CarreraRival>[
            CarreraRival(juegoId: 'juego', entrada: 1, carreras: 3),
          ],
        );
        expect(v.carrerasRivalEnEntrada, 3);
        expect(v.marcador.rival, 3);
        expect(v.marcador.nosotros, 2); // jugadas 3 y 6 de la secuencia
      },
    );

    test('sin carreras en esa entrada, el valor es 0', () {
      expect(vista(jugadas: 7, somosLocales: false).carrerasRivalEnEntrada, 0);
    });
  });

  group('situacionAntesDelUltimo', () {
    test('es la situación de la jugada anterior (sirve para corregir)', () {
      final Simulacion sim = simular(secuencia);
      for (int k = 1; k <= secuencia.length; k++) {
        final VistaCaptura v = vista(jugadas: k);
        expect(
          v.situacionAntesDelUltimo(),
          sim.situaciones[k - 1],
          reason: '$k',
        );
      }
    });

    test('sin eventos es la situación inicial', () {
      expect(vista().situacionAntesDelUltimo(), const SituacionJuego());
    });
  });

  test('eventos danados se informan como falla, no se ocultan', () {
    final Simulacion sim = simular(secuencia);
    final EventoTurno primero = sim.eventos.first;
    // Un evento de una entrada que no corresponde.
    final EventoTurno danado = EventoTurno(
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
      () => construirVista(
        juego: juegoDe(somosLocales: true),
        orden: orden,
        eventos: <EventoTurno>[danado],
        carrerasRival: const <CarreraRival>[],
      ),
      throwsA(isA<FallaRegla>()),
    );
  });

  group('misericordia', () {
    VistaCaptura conMarcador({
      required int entrada,
      required int nosotros,
      required int rival,
      bool somosLocales = true,
    }) => VistaCaptura(
      juego: juegoDe(somosLocales: somosLocales),
      orden: orden,
      eventos: const <EventoTurno>[],
      carrerasRival: const <CarreraRival>[],
      situacion: SituacionJuego(entrada: entrada),
      marcador: Marcador(
        nosotros: nosotros,
        rival: rival,
        nosotrosPorEntrada: const <int, int>{},
        rivalPorEntrada: const <int, int>{},
      ),
    );

    test('las entradas completas son las anteriores a la actual', () {
      expect(
        conMarcador(entrada: 1, nosotros: 0, rival: 0).entradasCompletas,
        0,
      );
      expect(
        conMarcador(entrada: 4, nosotros: 0, rival: 0).entradasCompletas,
        3,
      );
    });

    test('15 carreras de diferencia tras la 3.ª entrada avisan', () {
      final Misericordia? m = conMarcador(
        entrada: 4,
        nosotros: 1,
        rival: 16,
      ).misericordia;

      expect(m, isNotNull);
      expect(m!.ganamos, isFalse);
      expect(m.diferencia, 15);
      expect(m.entradas, 3);
    });

    test('con 14, o antes de la 3.ª entrada, no avisa', () {
      expect(
        conMarcador(entrada: 4, nosotros: 1, rival: 15).misericordia,
        isNull,
      );
      expect(
        conMarcador(entrada: 3, nosotros: 0, rival: 20).misericordia,
        isNull,
      );
    });

    test('tras la 5.ª entrada bastan 10, y a nuestro favor también avisa', () {
      final Misericordia? m = conMarcador(
        entrada: 6,
        nosotros: 14,
        rival: 4,
        somosLocales: false,
      ).misericordia;

      expect(m, isNotNull);
      expect(m!.ganamos, isTrue);
      expect(m.entradas, 5);
      expect(
        conMarcador(entrada: 5, nosotros: 14, rival: 4).misericordia,
        isNull,
      );
    });
  });
}
