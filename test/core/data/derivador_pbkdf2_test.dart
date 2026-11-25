import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/derivador_pbkdf2.dart';

void main() {
  test('el derivador en otro hilo da lo mismo que el directo', () async {
    const DerivadorPbkdf2Directo directo = DerivadorPbkdf2Directo();
    const DerivadorPbkdf2EnHilo enHilo = DerivadorPbkdf2EnHilo();
    final List<int> sal = List<int>.generate(16, (int i) => i * 7);

    final List<int> a = await directo.derivar(
      contrasena: 'contraseña ñ',
      sal: sal,
      iteraciones: 500,
    );
    final List<int> b = await enHilo.derivar(
      contrasena: 'contraseña ñ',
      sal: sal,
      iteraciones: 500,
    );

    expect(a, hasLength(32));
    expect(b, a);
  });
}
