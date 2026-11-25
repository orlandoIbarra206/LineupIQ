import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/domain/nombre_usuario.dart';

void main() {
  group('NombreUsuario.validar', () {
    test('acepta nombres normales, con espacios, acentos y números', () {
      for (final String nombre in <String>[
        'Ana',
        '  Ana  ',
        'Coach Ibarra',
        'José Ángel Núñez',
        'entrenador01',
        'a',
      ]) {
        expect(NombreUsuario.validar(nombre), isNull, reason: nombre);
      }
    });

    test('vacío o solo espacios es vacío', () {
      expect(NombreUsuario.validar(null), ErrorNombreUsuario.vacio);
      expect(NombreUsuario.validar(''), ErrorNombreUsuario.vacio);
      expect(NombreUsuario.validar('   '), ErrorNombreUsuario.vacio);
    });

    test('pasa de 40 caracteres es largo; 40 todavía sirve', () {
      final String justo = 'x' * NombreUsuario.largoMaximo;
      expect(NombreUsuario.validar(justo), isNull);
      expect(NombreUsuario.validar('${justo}x'), ErrorNombreUsuario.largo);
      // Los espacios de los extremos no cuentan.
      expect(NombreUsuario.validar('  $justo  '), isNull);
    });
  });
}
