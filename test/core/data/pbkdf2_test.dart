import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/pbkdf2.dart';

String hex(List<int> bytes) =>
    bytes.map((int b) => b.toRadixString(16).padLeft(2, '0')).join();

List<int> t(String s) => utf8.encode(s);

/// Vectores de referencia: los de la RFC 7914 (sección 11) y los calculados con
/// `hashlib.pbkdf2_hmac` de Python. Si la función cambia un solo bit, todas las
/// contraseñas ya guardadas dejarían de servir, así que esto es lo que más
/// importa de la criptografía.
void main() {
  group('pbkdf2HmacSha256', () {
    test('RFC 7914: "passwd" / "salt", 1 iteración, 64 bytes', () {
      expect(
        hex(
          pbkdf2HmacSha256(
            contrasena: t('passwd'),
            sal: t('salt'),
            iteraciones: 1,
            largo: 64,
          ),
        ),
        '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc'
        '49ca9cccf179b645991664b39d77ef317c71b845b1e30bd509112041d3a19783',
      );
    });

    test('"password" / "salt" con 1, 2 y 4096 iteraciones', () {
      const Map<int, String> esperado = <int, String>{
        1: '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
        2: 'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
        4096:
            'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
      };
      for (final MapEntry<int, String> e in esperado.entries) {
        expect(
          hex(
            pbkdf2HmacSha256(
              contrasena: t('password'),
              sal: t('salt'),
              iteraciones: e.key,
            ),
          ),
          e.value,
          reason: '${e.key} iteraciones',
        );
      }
    });

    test('una salida de 40 bytes (más de un bloque de SHA-256) coincide', () {
      expect(
        hex(
          pbkdf2HmacSha256(
            contrasena: t('password'),
            sal: t('saltSALTsaltSALTsaltSALTsaltSALTsalt'),
            iteraciones: 4096,
            largo: 40,
          ),
        ),
        '8e70c0ba9534b27932730a52fa8d39ecd97a88ec82cca2201f0b2b309f12a12b'
        '44b5bd42213e0791',
      );
    });

    test('acentos, eñes y emojis se tratan como UTF-8', () {
      expect(
        hex(
          pbkdf2HmacSha256(
            contrasena: t('contraseña-ñ-🙂'),
            sal: List<int>.generate(16, (int i) => i),
            iteraciones: 1000,
          ),
        ),
        'b4ac9aa1533678f93a1248e3990c8b00c662e04f8b869b05fcc1e1826447edca',
      );
    });

    test('una contraseña vacía también tiene hash (no lanza)', () {
      expect(
        hex(
          pbkdf2HmacSha256(contrasena: <int>[], sal: t('salt'), iteraciones: 3),
        ),
        '5ddf839afa2d5fb4be56e1a0f48917617559bef61ec122bfca1c7f75ac8f401d',
      );
    });

    test('es determinista y distingue contraseña y sal', () {
      List<int> h(String p, String s) =>
          pbkdf2HmacSha256(contrasena: t(p), sal: t(s), iteraciones: 10);
      expect(h('a', 's'), h('a', 's'));
      expect(h('a', 's'), isNot(h('b', 's')));
      expect(h('a', 's'), isNot(h('a', 't')));
    });

    test('rechaza iteraciones o largo no positivos', () {
      expect(
        () => pbkdf2HmacSha256(contrasena: t('a'), sal: t('s'), iteraciones: 0),
        throwsArgumentError,
      );
      expect(
        () => pbkdf2HmacSha256(
          contrasena: t('a'),
          sal: t('s'),
          iteraciones: 1,
          largo: 0,
        ),
        throwsArgumentError,
      );
    });
  });
}
