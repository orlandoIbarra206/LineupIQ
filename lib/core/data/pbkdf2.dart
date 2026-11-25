import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// PBKDF2 con HMAC-SHA-256 (RFC 8018, sección 5.2): convierte una contraseña y
/// una sal en una clave de [largo] bytes repitiendo [iteraciones] veces el
/// HMAC. Es **lento a propósito**: cada intento de adivinar la contraseña cuesta
/// lo mismo que una comprobación legítima.
///
/// Función pura: mismo resultado para las mismas entradas. Probada contra los
/// vectores de referencia (ver `test/core/data/pbkdf2_test.dart`).
Uint8List pbkdf2HmacSha256({
  required List<int> contrasena,
  required List<int> sal,
  required int iteraciones,
  int largo = 32,
}) {
  if (iteraciones < 1) throw ArgumentError.value(iteraciones, 'iteraciones');
  if (largo < 1) throw ArgumentError.value(largo, 'largo');

  const int h = 32; // bytes de salida de SHA-256
  final Hmac hmac = Hmac(sha256, contrasena);
  final int bloques = (largo + h - 1) ~/ h;
  final Uint8List salida = Uint8List(bloques * h);

  for (int i = 1; i <= bloques; i++) {
    // U1 = HMAC(contraseña, sal || INT_32_BE(i))
    final Uint8List entrada = Uint8List(sal.length + 4)
      ..setRange(0, sal.length, sal);
    ByteData.sublistView(entrada).setUint32(sal.length, i);

    List<int> u = hmac.convert(entrada).bytes;
    final Uint8List t = Uint8List.fromList(u);
    for (int j = 1; j < iteraciones; j++) {
      u = hmac.convert(u).bytes;
      for (int k = 0; k < h; k++) {
        t[k] ^= u[k];
      }
    }
    salida.setRange((i - 1) * h, i * h, t);
  }
  return Uint8List.sublistView(salida, 0, largo);
}
