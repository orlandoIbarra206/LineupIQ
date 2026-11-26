import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/preferencia_archivo.dart';

/// El archivo donde viven la cuenta y los intentos fallidos, fuera de la base
/// cifrada. Si falla, la app no abre o pierde la cuenta, así que se prueba con
/// archivos de verdad.
void main() {
  late Directory carpeta;
  late File archivo;

  setUp(() {
    carpeta = Directory.systemTemp.createTempSync('lineupiq_acceso_');
    archivo = File('${carpeta.path}/acceso.json');
  });

  tearDown(() => carpeta.deleteSync(recursive: true));

  PreferenciaRepositorioArchivo abrir() =>
      PreferenciaRepositorioArchivo(() async => archivo);

  test(
    'guarda, lee y quita, y lo guardado sobrevive a otra apertura',
    () async {
      final PreferenciaRepositorioArchivo uno = abrir();
      expect(await uno.obtener('cuenta.usuario'), isNull);

      await uno.guardar('cuenta.usuario', 'Ana');
      await uno.guardar('acceso.fallos', '3');
      expect(await uno.obtener('cuenta.usuario'), 'Ana');

      // Otra instancia (la app abierta de nuevo) lee lo mismo del disco.
      final PreferenciaRepositorioArchivo dos = abrir();
      expect(await dos.obtener('cuenta.usuario'), 'Ana');
      expect(await dos.obtener('acceso.fallos'), '3');

      await dos.eliminar('acceso.fallos');
      expect(await abrir().obtener('acceso.fallos'), isNull);
      expect(await abrir().obtener('cuenta.usuario'), 'Ana');
    },
  );

  test('un archivo dañado se lee como vacío en vez de romper la app', () async {
    archivo.writeAsStringSync('{esto no es json');

    expect(await abrir().obtener('cuenta.usuario'), isNull);
    // Y se puede volver a guardar encima.
    final PreferenciaRepositorioArchivo r = abrir();
    await r.guardar('cuenta.usuario', 'Beto');
    expect(await abrir().obtener('cuenta.usuario'), 'Beto');
  });

  test('ignora valores que no son texto', () async {
    archivo.writeAsStringSync('{"a": 1, "b": "ok", "c": null}');

    final PreferenciaRepositorioArchivo r = abrir();
    expect(await r.obtener('a'), isNull);
    expect(await r.obtener('b'), 'ok');
  });

  test('escribe de forma atómica: no deja el archivo temporal', () async {
    final PreferenciaRepositorioArchivo r = abrir();
    await r.guardar('a', '1');
    await r.eliminar('a');

    expect(File('${archivo.path}.tmp').existsSync(), isFalse);
    expect(archivo.existsSync(), isTrue);
  });

  test('varias escrituras seguidas sin esperar quedan en orden', () async {
    final PreferenciaRepositorioArchivo r = abrir();

    await Future.wait(<Future<void>>[
      r.guardar('a', '1'),
      r.guardar('a', '2'),
      r.guardar('b', '3'),
      r.eliminar('b'),
      r.guardar('a', '4'),
    ]);

    final PreferenciaRepositorioArchivo leida = abrir();
    expect(await leida.obtener('a'), '4');
    expect(await leida.obtener('b'), isNull);
  });

  test('observar da el valor de ahora y cada cambio de esa clave', () async {
    final PreferenciaRepositorioArchivo r = abrir();
    await r.guardar('a', '1');

    final Future<List<String?>> vistos = r.observar('a').take(3).toList();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await r.guardar('otra', 'x'); // otra clave: no cuenta
    await r.guardar('a', '2');
    await r.eliminar('a');

    expect(await vistos.timeout(const Duration(seconds: 2)), <String?>[
      '1',
      '2',
      null,
    ]);
  });

  test('crea la carpeta si todavía no existe', () async {
    final File anidado = File('${carpeta.path}/nueva/carpeta/acceso.json');
    final PreferenciaRepositorioArchivo r = PreferenciaRepositorioArchivo(
      () async => anidado,
    );

    await r.guardar('a', '1');

    expect(anidado.existsSync(), isTrue);
  });
}
