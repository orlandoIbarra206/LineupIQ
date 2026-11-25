import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Quién entrega la llave con la que se abre la base de datos cifrada.
///
/// Es lo único que la base necesita de la cuenta: sin cuenta no hay llave (la
/// base está en claro y se cifra al crear la cuenta); con cuenta, la base **no
/// se abre** hasta que la contraseña (o el código de recuperación) desbloquea
/// la llave.
abstract interface class LlaveDeBase {
  /// `null` si todavía no hay cuenta; si la hay, espera a que se desbloquee.
  Future<List<int>?> esperarLlave();
}

/// La llave de 256 bits que cifra la base de datos y cómo se guarda.
///
/// La llave **nunca cambia ni se guarda en claro**: se genera al azar al crear
/// la cuenta y se guarda *envuelta* dentro de cada credencial (la de la
/// contraseña y la del código de recuperación). Cada credencial parte de una
/// clave "maestra" (el resultado de la función lenta PBKDF2 sobre la contraseña
/// o el código) de la que salen dos valores independientes:
///
/// - el **verificador** (para saber si la contraseña es la correcta), y
/// - un **relleno** de 32 bytes con el que se envuelve la llave (un XOR).
///
/// Como el relleno sale de una sal única y la llave es la misma siempre, no se
/// reutiliza nunca para dos mensajes distintos: es un cifrado de un solo uso.
/// Sin la contraseña (o el código) no hay forma de sacar la llave del archivo, y
/// cambiar la contraseña solo vuelve a envolver la misma llave: no hay que
/// recifrar la base.
abstract final class LlaveDeDatos {
  /// Bytes de la llave (256 bits).
  static const int largo = 32;

  /// Una llave nueva al azar. Con `Random.secure()` en la app.
  static List<int> generar(Random azar) => <int>[
    for (int i = 0; i < largo; i++) azar.nextInt(256),
  ];

  /// Lo que se guarda para reconocer la contraseña (no revela la maestra).
  static List<int> verificador(List<int> maestra) =>
      _derivar(maestra, 'lineupiq/verificar');

  /// Envuelve [llave] con la maestra de una credencial.
  static List<int> envolver(List<int> llave, List<int> maestra) =>
      _xor(llave, _derivar(maestra, 'lineupiq/envolver'));

  /// Saca la llave de [envuelta] con la maestra de su credencial. `null` si lo
  /// guardado no tiene el tamaño de una llave (dañado o de otra versión).
  static List<int>? desenvolver(List<int> envuelta, List<int> maestra) {
    if (envuelta.length != largo) return null;
    return _xor(envuelta, _derivar(maestra, 'lineupiq/envolver'));
  }

  /// La llave como texto hexadecimal, para `PRAGMA hexkey`.
  static String hex(List<int> llave) =>
      llave.map((int b) => b.toRadixString(16).padLeft(2, '0')).join();

  static List<int> _derivar(List<int> maestra, String etiqueta) =>
      Hmac(sha256, maestra).convert(utf8.encode(etiqueta)).bytes;

  static List<int> _xor(List<int> a, List<int> b) => <int>[
    for (int i = 0; i < a.length; i++) a[i] ^ b[i],
  ];
}
