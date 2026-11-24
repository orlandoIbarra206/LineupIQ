import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/features/equipo/domain/validacion_jugador.dart';

void main() {
  group('nombre', () {
    test('vacío o solo espacios es inválido', () {
      expect(ValidacionJugador.nombre(null), ErrorNombreJugador.vacio);
      expect(ValidacionJugador.nombre(''), ErrorNombreJugador.vacio);
      expect(ValidacionJugador.nombre('   '), ErrorNombreJugador.vacio);
    });

    test('hasta 80 caracteres es válido, 81 no', () {
      expect(ValidacionJugador.nombre('a' * 80), isNull);
      expect(ValidacionJugador.nombre('a' * 81), ErrorNombreJugador.largo);
    });

    test('los espacios de los lados no cuentan para el largo', () {
      expect(ValidacionJugador.nombre('  ${'a' * 80}  '), isNull);
    });

    test('un nombre normal es válido', () {
      expect(ValidacionJugador.nombre('Ana Ramírez'), isNull);
    });
  });

  group('número', () {
    test('vacío es válido y significa "sin número"', () {
      expect(ValidacionJugador.numeroValido(null), isTrue);
      expect(ValidacionJugador.numeroValido(''), isTrue);
      expect(ValidacionJugador.numeroValido('  '), isTrue);
      expect(ValidacionJugador.numero(''), isNull);
      expect(ValidacionJugador.numero(null), isNull);
    });

    test('de 0 a 999 es válido', () {
      for (final String t in <String>['0', '7', '10', '99', '999', ' 12 ']) {
        expect(ValidacionJugador.numeroValido(t), isTrue, reason: t);
      }
      expect(ValidacionJugador.numero('0'), 0);
      expect(ValidacionJugador.numero(' 12 '), 12);
      expect(ValidacionJugador.numero('999'), 999);
    });

    test('negativo, fuera de rango o con letras es inválido', () {
      for (final String t in <String>['-1', '1000', 'a', '1.5', '12a']) {
        expect(ValidacionJugador.numeroValido(t), isFalse, reason: t);
      }
    });
  });
}
