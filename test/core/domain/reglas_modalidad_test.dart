import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/core/domain/reglas_modalidad.dart';

void main() {
  const ReglasModalidad liga = ReglasModalidad.liga;

  group('las reglas de la liga', () {
    test('7 entradas, 10 bateadores, sin bateador designado y con robos', () {
      expect(liga.entradas, 7);
      expect(liga.bateadoresEnOrden, 10);
      expect(liga.bateadorDesignado, isFalse);
      expect(liga.permiteRobos, isTrue);
    });

    test('las dos modalidades comparten las reglas de la liga', () {
      for (final TipoJuego tipo in TipoJuego.values) {
        expect(ReglasModalidad.de(tipo), same(liga));
      }
    });

    test('no se ofrece el bateador designado y sí el jardinero extra', () {
      expect(liga.posiciones, isNot(contains(Posicion.bateadorDesignado)));
      expect(liga.posiciones, contains(Posicion.jardineroExtra));
      expect(liga.posiciones, hasLength(Posicion.values.length - 1));
    });
  });

  group('regla de misericordia', () {
    test('no aplica antes de completar 3 entradas', () {
      expect(liga.diferenciaParaTerminar(0), isNull);
      expect(liga.diferenciaParaTerminar(2), isNull);
    });

    test('15 carreras desde la 3.ª entrada y 10 desde la 5.ª', () {
      expect(liga.diferenciaParaTerminar(3), 15);
      expect(liga.diferenciaParaTerminar(4), 15);
      expect(liga.diferenciaParaTerminar(5), 10);
      expect(liga.diferenciaParaTerminar(9), 10);
    });

    test('se cumple con la diferencia exacta, a favor o en contra', () {
      final Misericordia? perdiendo = liga.misericordiaCumplida(
        entradasCompletas: 3,
        nosotros: 2,
        rival: 17,
      );
      expect(perdiendo, isNotNull);
      expect(perdiendo!.ganamos, isFalse);
      expect(perdiendo.diferencia, 15);
      expect(perdiendo.entradas, 3);

      final Misericordia? ganando = liga.misericordiaCumplida(
        entradasCompletas: 5,
        nosotros: 12,
        rival: 2,
      );
      expect(ganando, isNotNull);
      expect(ganando!.ganamos, isTrue);
      expect(ganando.diferencia, 10);
    });

    test('no se cumple con una carrera menos ni antes de tiempo', () {
      for (final (int, int, int) caso in <(int, int, int)>[
        (3, 0, 14), // 14 < 15
        (4, 0, 14), // la de 10 todavía no aplica
        (5, 0, 9), // 9 < 10
        (2, 0, 20), // faltan entradas
        (6, 7, 7), // empate
      ]) {
        expect(
          liga.misericordiaCumplida(
            entradasCompletas: caso.$1,
            nosotros: caso.$2,
            rival: caso.$3,
          ),
          isNull,
          reason: '$caso',
        );
      }
    });
  });
}
