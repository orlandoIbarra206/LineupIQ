import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/credencial.dart';
import 'package:lineupiq/core/data/formato_respaldo.dart';
import 'package:lineupiq/core/data/llave_de_datos.dart';
import 'package:lineupiq/core/errors/falla.dart';

void main() {
  final List<int> llave = LlaveDeDatos.generar(Random(1));
  final String credencial = Credencial(
    iteraciones: 2,
    sal: List<int>.filled(16, 3),
    hash: List<int>.filled(32, 4),
    llave: llave,
  ).codificar();
  final Uint8List base = Uint8List.fromList(
    List<int>.generate(5000, (int i) => i % 251),
  );

  EncabezadoRespaldo encabezado({int esquema = 1, String? huella}) =>
      EncabezadoRespaldo(
        creadoEn: DateTime.utc(2026, 11, 26, 18, 30),
        usuario: 'Ana Pérez',
        contrasena: credencial,
        recuperacion: credencial,
        esquema: esquema,
        sha256: huella ?? FormatoRespaldo.huella(base),
      );

  void esperaMotivo(void Function() accion, MotivoRespaldo motivo) {
    expect(
      accion,
      throwsA(
        isA<FallaRespaldo>().having(
          (FallaRespaldo f) => f.motivo,
          'motivo',
          motivo,
        ),
      ),
    );
  }

  test('lo que se escribe es lo que se lee', () {
    final Uint8List archivo = FormatoRespaldo.codificar(encabezado(), base);

    final ContenidoRespaldo leido = FormatoRespaldo.decodificar(archivo);

    expect(leido.encabezado.usuario, 'Ana Pérez');
    expect(leido.encabezado.creadoEn, DateTime.utc(2026, 11, 26, 18, 30));
    expect(leido.encabezado.esquema, 1);
    expect(leido.encabezado.contrasena, credencial);
    expect(leido.base, base);
  });

  test('un archivo cualquiera no es un respaldo', () {
    esperaMotivo(
      () =>
          FormatoRespaldo.decodificar(Uint8List.fromList(utf8.encode('hola'))),
      MotivoRespaldo.noEsRespaldo,
    );
    esperaMotivo(
      () => FormatoRespaldo.decodificar(
        Uint8List.fromList(utf8.encode('SQLite format 3\u0000 con datos')),
      ),
      MotivoRespaldo.noEsRespaldo,
    );
    esperaMotivo(
      () => FormatoRespaldo.decodificar(Uint8List(0)),
      MotivoRespaldo.noEsRespaldo,
    );
  });

  test('un respaldo cortado, alterado o sin base está dañado', () {
    final Uint8List archivo = FormatoRespaldo.codificar(encabezado(), base);

    // Cortado a la mitad.
    esperaMotivo(
      () => FormatoRespaldo.decodificar(
        Uint8List.sublistView(archivo, 0, archivo.length - 100),
      ),
      MotivoRespaldo.danado,
    );
    // Un byte distinto en la base.
    final Uint8List alterado = Uint8List.fromList(archivo);
    alterado[alterado.length - 10] ^= 0xFF;
    esperaMotivo(
      () => FormatoRespaldo.decodificar(alterado),
      MotivoRespaldo.danado,
    );
    // Solo el encabezado, sin base.
    final Uint8List sinBase = FormatoRespaldo.codificar(
      encabezado(huella: FormatoRespaldo.huella(<int>[])),
      Uint8List(0),
    );
    esperaMotivo(
      () => FormatoRespaldo.decodificar(sinBase),
      MotivoRespaldo.danado,
    );
  });

  test('un encabezado sin credenciales válidas está dañado', () {
    final Uint8List archivo = FormatoRespaldo.codificar(
      EncabezadoRespaldo(
        creadoEn: DateTime.utc(2026, 1, 1),
        usuario: 'Ana',
        contrasena: 'no-es-una-credencial',
        recuperacion: credencial,
        esquema: 1,
        sha256: FormatoRespaldo.huella(base),
      ),
      base,
    );

    esperaMotivo(
      () => FormatoRespaldo.decodificar(archivo),
      MotivoRespaldo.danado,
    );
  });

  test('un formato más nuevo que el que entiende la app se rechaza', () {
    final Uint8List archivo = FormatoRespaldo.codificar(encabezado(), base);
    archivo[8] = FormatoRespaldo.version + 1;

    esperaMotivo(
      () => FormatoRespaldo.decodificar(archivo),
      MotivoRespaldo.deVersionNueva,
    );
  });

  test('el archivo no deja ver los datos de la base ni la llave', () {
    final Uint8List archivo = FormatoRespaldo.codificar(encabezado(), base);
    final String texto = latin1.decode(archivo);

    // Lo que sí va en claro: de quién es y cuándo se hizo.
    expect(texto, contains('Ana'));
    // La llave de la base va envuelta dentro de la credencial, nunca suelta.
    expect(texto, isNot(contains(LlaveDeDatos.hex(llave))));
  });
}
