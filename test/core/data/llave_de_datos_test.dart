import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/llave_de_datos.dart';

void main() {
  final List<int> maestra = List<int>.generate(32, (int i) => i + 1);
  final List<int> otraMaestra = List<int>.generate(32, (int i) => 200 - i);

  test('la llave se genera de 32 bytes y no se repite', () {
    final Random azar = Random.secure();
    final List<int> a = LlaveDeDatos.generar(azar);
    expect(a, hasLength(32));
    expect(LlaveDeDatos.generar(azar), isNot(a));
  });

  test('envolver y desenvolver devuelven la misma llave', () {
    final List<int> llave = LlaveDeDatos.generar(Random(1));
    final List<int> envuelta = LlaveDeDatos.envolver(llave, maestra);

    expect(envuelta, isNot(llave));
    expect(LlaveDeDatos.desenvolver(envuelta, maestra), llave);
  });

  test('con otra contraseña sale otra llave, no la verdadera', () {
    final List<int> llave = LlaveDeDatos.generar(Random(2));
    final List<int> envuelta = LlaveDeDatos.envolver(llave, maestra);

    expect(LlaveDeDatos.desenvolver(envuelta, otraMaestra), isNot(llave));
  });

  test('el verificador no revela la maestra y es distinto por contraseña', () {
    final List<int> verificador = LlaveDeDatos.verificador(maestra);

    expect(verificador, hasLength(32));
    expect(verificador, isNot(maestra));
    expect(LlaveDeDatos.verificador(otraMaestra), isNot(verificador));
  });

  test('lo guardado con otro tamaño no se acepta como llave', () {
    expect(LlaveDeDatos.desenvolver(<int>[1, 2, 3], maestra), isNull);
    expect(LlaveDeDatos.desenvolver(<int>[], maestra), isNull);
  });

  test('hex escribe dos dígitos por byte', () {
    expect(LlaveDeDatos.hex(<int>[0, 1, 15, 16, 255]), '00010f10ff');
  });
}
