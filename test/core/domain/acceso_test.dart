import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/domain/acceso.dart';

void main() {
  group('ReglasContrasena', () {
    test('acepta de 6 a 64 caracteres, con espacios y símbolos', () {
      for (final String c in <String>[
        'abcdef',
        'con espacios 1',
        'ñandú-2026!',
        'x' * 64,
        '      ', // seis espacios: cuentan como caracteres
      ]) {
        expect(ReglasContrasena.validar(c), isNull, reason: c);
      }
    });

    test('vacía, corta o larga', () {
      expect(ReglasContrasena.validar(null), ErrorContrasena.vacia);
      expect(ReglasContrasena.validar(''), ErrorContrasena.vacia);
      expect(ReglasContrasena.validar('12345'), ErrorContrasena.corta);
      expect(ReglasContrasena.validar('x' * 65), ErrorContrasena.larga);
    });

    test('no recorta los espacios de los extremos', () {
      expect(ReglasContrasena.validar(' 1234 '), isNull); // 6 con los espacios
      expect(ReglasContrasena.validar(' 123 '), ErrorContrasena.corta);
    });
  });

  group('PoliticaIntentos', () {
    test('los primeros cinco fallos no esperan', () {
      for (int i = 0; i < 5; i++) {
        expect(PoliticaIntentos.espera(i), isNull, reason: '$i fallos');
      }
    });

    test('desde el quinto fallo la espera crece: 30 s, 1, 5, 15 min y 1 h', () {
      expect(PoliticaIntentos.espera(5), const Duration(seconds: 30));
      expect(PoliticaIntentos.espera(6), const Duration(minutes: 1));
      expect(PoliticaIntentos.espera(7), const Duration(minutes: 5));
      expect(PoliticaIntentos.espera(8), const Duration(minutes: 15));
      expect(PoliticaIntentos.espera(9), const Duration(hours: 1));
      expect(PoliticaIntentos.espera(500), const Duration(hours: 1));
    });

    test('cuántos intentos quedan antes de esperar', () {
      expect(PoliticaIntentos.restantes(0), 5);
      expect(PoliticaIntentos.restantes(3), 2);
      expect(PoliticaIntentos.restantes(5), 0);
      expect(PoliticaIntentos.restantes(8), 0); // nunca negativo
    });
  });

  group('CodigoRecuperacion', () {
    test('el alfabeto son 32 símbolos sin los que se confunden', () {
      expect(CodigoRecuperacion.alfabeto, hasLength(32));
      expect(CodigoRecuperacion.alfabeto.split('').toSet(), hasLength(32));
      for (final String raro in <String>['0', 'O', '1', 'I']) {
        expect(CodigoRecuperacion.alfabeto, isNot(contains(raro)));
      }
    });

    test('formatear separa en cuatro grupos de cuatro', () {
      expect(
        CodigoRecuperacion.formatear('ABCDEFGHJKLMNPQR'),
        'ABCD-EFGH-JKLM-NPQR',
      );
      expect(CodigoRecuperacion.formatear('ABCDEF'), 'ABCD-EF');
      expect(CodigoRecuperacion.formatear(''), '');
    });

    test('normalizar ignora mayúsculas, guiones, espacios y símbolos', () {
      expect(
        CodigoRecuperacion.normalizar(' abcd-efgh jklm.npqr '),
        'ABCDEFGHJKLMNPQR',
      );
      // Lo que no existe en el alfabeto se descarta.
      expect(CodigoRecuperacion.normalizar('A0B1C-ñ-D'), 'ABCD');
    });

    test('tieneForma pide exactamente 16 símbolos válidos', () {
      expect(CodigoRecuperacion.tieneForma('ABCD-EFGH-JKLM-NPQR'), isTrue);
      expect(CodigoRecuperacion.tieneForma('abcdefghjklmnpqr'), isTrue);
      expect(CodigoRecuperacion.tieneForma('ABCD-EFGH-JKLM-NPQ'), isFalse);
      expect(CodigoRecuperacion.tieneForma('ABCD-EFGH-JKLM-NPQRS'), isFalse);
      expect(CodigoRecuperacion.tieneForma(''), isFalse);
    });
  });

  group('EstadoAcceso', () {
    test('los estados con los mismos datos son iguales', () {
      expect(const SinCuenta(), const SinCuenta());
      expect(const Abierta(usuario: 'Ana'), const Abierta(usuario: 'Ana'));
      expect(const Abierta(usuario: 'Ana'), isNot(const Abierta(usuario: 'B')));
      expect(
        Bloqueada(
          usuario: 'Ana',
          intentosFallidos: 2,
          esperaHasta: DateTime(2026),
        ),
        Bloqueada(
          usuario: 'Ana',
          intentosFallidos: 2,
          esperaHasta: DateTime(2026),
        ),
      );
      expect(
        const Bloqueada(usuario: 'Ana'),
        isNot(const Bloqueada(usuario: 'Ana', intentosFallidos: 1)),
      );
      expect(
        const Bloqueada(usuario: 'Ana'),
        isNot(const Abierta(usuario: 'Ana')),
      );
    });
  });
}
