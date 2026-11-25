import 'dart:convert';
import 'dart:isolate';

import '../domain/servicios.dart';
import 'pbkdf2.dart';

/// Deriva la clave en **otro hilo** (`Isolate.run`): con 150 000 iteraciones el
/// cálculo tarda del orden de un segundo en un teléfono, y en el hilo de la
/// interfaz congelaría la pantalla. Es el que usa la app.
class DerivadorPbkdf2EnHilo implements DerivadorDeClave {
  const DerivadorPbkdf2EnHilo();

  @override
  Future<List<int>> derivar({
    required String contrasena,
    required List<int> sal,
    required int iteraciones,
  }) {
    final List<int> bytes = utf8.encode(contrasena);
    return Isolate.run<List<int>>(
      () => pbkdf2HmacSha256(
        contrasena: bytes,
        sal: sal,
        iteraciones: iteraciones,
      ),
    );
  }
}

/// El mismo cálculo en el hilo actual. Sirve para las pruebas, que usan pocas
/// iteraciones y no pueden esperar a un hilo aparte con el reloj falso de los
/// widgets.
class DerivadorPbkdf2Directo implements DerivadorDeClave {
  const DerivadorPbkdf2Directo();

  @override
  Future<List<int>> derivar({
    required String contrasena,
    required List<int> sal,
    required int iteraciones,
  }) async => pbkdf2HmacSha256(
    contrasena: utf8.encode(contrasena),
    sal: sal,
    iteraciones: iteraciones,
  );
}
