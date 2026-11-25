import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/credencial.dart';

void main() {
  const Credencial ejemplo = Credencial(
    iteraciones: 150000,
    sal: <int>[1, 2, 3, 250, 251, 252, 253, 254, 255, 0, 9, 8, 7, 6, 5, 4],
    hash: <int>[10, 20, 30, 40, 50, 60, 70, 80, 255, 254, 253, 0, 1, 2, 3, 4],
  );

  group('Credencial', () {
    test('se guarda como un texto versionado y se lee igual', () {
      final String texto = ejemplo.codificar();

      expect(texto, startsWith(r'pbkdf2-sha256$150000$'));
      expect(texto, isNot(contains('='))); // base64 sin relleno
      final Credencial? leida = Credencial.decodificar(texto);
      expect(leida, isNotNull);
      expect(leida!.iteraciones, 150000);
      expect(leida.sal, ejemplo.sal);
      expect(leida.hash, ejemplo.hash);
    });

    test('con la llave envuelta se guarda y se lee igual', () {
      const Credencial conLlave = Credencial(
        iteraciones: 10,
        sal: <int>[1, 2, 3, 4],
        hash: <int>[5, 6, 7, 8],
        llave: <int>[9, 10, 11, 12, 13, 14, 15, 16],
      );

      final Credencial? leida = Credencial.decodificar(conLlave.codificar());

      expect(leida!.llave, conLlave.llave);
      expect(leida.hash, conLlave.hash);
      // Una credencial de antes (sin llave) se sigue leyendo, con la llave vacía.
      expect(Credencial.decodificar(ejemplo.codificar())!.llave, isEmpty);
    });

    test('lo dañado, vacío o de otra versión se lee como "no hay"', () {
      for (final String? texto in <String?>[
        null,
        '',
        'basura',
        r'pbkdf2-sha256$150000$soloUnaParte',
        r'otro-algoritmo$150000$AQID$BAUG',
        r'pbkdf2-sha256$cero$AQID$BAUG',
        r'pbkdf2-sha256$0$AQID$BAUG',
        r'pbkdf2-sha256$-5$AQID$BAUG',
        r'pbkdf2-sha256$100$$BAUG', // sin sal
        r'pbkdf2-sha256$100$AQID$', // sin hash
        r'pbkdf2-sha256$100$@@@@$BAUG', // base64 inválido
        r'pbkdf2-sha256$100$AQID$BAUG$extra',
      ]) {
        expect(Credencial.decodificar(texto), isNull, reason: '$texto');
      }
    });

    test('coincideCon compara el hash completo', () {
      expect(ejemplo.coincideCon(List<int>.of(ejemplo.hash)), isTrue);
      // Distinto en el primer, el último y un byte del medio.
      for (final int i in <int>[0, 7, ejemplo.hash.length - 1]) {
        final List<int> otro = List<int>.of(ejemplo.hash);
        otro[i] ^= 1;
        expect(ejemplo.coincideCon(otro), isFalse, reason: 'byte $i');
      }
      // Largo distinto.
      expect(ejemplo.coincideCon(ejemplo.hash.sublist(1)), isFalse);
      expect(ejemplo.coincideCon(<int>[...ejemplo.hash, 0]), isFalse);
      expect(ejemplo.coincideCon(<int>[]), isFalse);
    });
  });
}
