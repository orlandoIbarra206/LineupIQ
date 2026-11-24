import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/features/juegos/domain/validacion_juego.dart';

void main() {
  group('rival', () {
    test('vacío o solo espacios es inválido', () {
      expect(ValidacionJuego.rival(null), ErrorRival.vacio);
      expect(ValidacionJuego.rival(''), ErrorRival.vacio);
      expect(ValidacionJuego.rival('   '), ErrorRival.vacio);
    });

    test('hasta 80 caracteres es válido, 81 no', () {
      expect(ValidacionJuego.rival('a' * 80), isNull);
      expect(ValidacionJuego.rival('a' * 81), ErrorRival.largo);
      expect(ValidacionJuego.rival('Cuervos'), isNull);
    });
  });

  group('entradas', () {
    test('de 1 a 20 es válido', () {
      for (final String t in <String>['1', '7', '20', ' 9 ']) {
        expect(ValidacionJuego.entradasValidas(t), isTrue, reason: t);
      }
    });

    test('vacío, cero, mayor a 20 o con letras es inválido', () {
      for (final String t in <String>['', '0', '21', '-1', 'a', '7.5']) {
        expect(ValidacionJuego.entradasValidas(t), isFalse, reason: t);
      }
      expect(ValidacionJuego.entradasValidas(null), isFalse);
    });
  });

  group('bateadores en el orden', () {
    test('de 1 a 30 es válido', () {
      for (final String t in <String>['1', '9', '10', '30']) {
        expect(ValidacionJuego.bateadoresValidos(t), isTrue, reason: t);
      }
    });

    test('vacío, cero o mayor a 30 es inválido', () {
      for (final String t in <String>['', '0', '31', 'x']) {
        expect(ValidacionJuego.bateadoresValidos(t), isFalse, reason: t);
      }
    });
  });

  test('entero convierte un texto ya validado', () {
    expect(ValidacionJuego.entero(' 12 '), 12);
  });
}
