import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/abrir_base_de_datos.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/data/llave_de_datos.dart';
import 'package:lineupiq/core/data/repositorio_equipo_drift.dart';
import 'package:lineupiq/core/domain/enums.dart';

/// Con el archivo de verdad y la librería de SQLite que cifra (la misma que usa
/// la app): lo que se guarda en el disco no se puede leer sin la llave.
void main() {
  late Directory carpeta;
  late String ruta;
  final List<int> llave = LlaveDeDatos.generar(Random(5));
  final String hex = LlaveDeDatos.hex(llave);
  const String nombreEquipo = 'Halcones Secretos';

  setUp(() {
    carpeta = Directory.systemTemp.createTempSync('lineupiq_cifrada_');
    ruta = '${carpeta.path}${Platform.pathSeparator}base.sqlite';
  });

  tearDown(() => carpeta.deleteSync(recursive: true));

  Future<void> crearEquipo(BaseDeDatos db) async {
    await RepositorioEquipoDrift(
      db,
      () => 'equipo-1',
      DateTime.now,
    ).crear(nombre: nombreEquipo, tipoJuego: TipoJuego.slowpitch);
  }

  Future<List<String>> equipos(BaseDeDatos db) async => <String>[
    for (final EquipoFila e in await db.select(db.equipos).get()) e.nombre,
  ];

  bool enClaro() {
    final Uint8List bytes = File(ruta).readAsBytesSync();
    final String texto = String.fromCharCodes(bytes);
    return texto.startsWith('SQLite format 3') || texto.contains(nombreEquipo);
  }

  test(
    'la base abierta en claro se cifra en su sitio y sigue funcionando',
    () async {
      final BaseDeDatos db = BaseDeDatos(NativeDatabase(File(ruta)));
      await crearEquipo(db);
      expect(enClaro(), isTrue); // antes de cifrar se lee a simple vista

      await cifrarBaseAbierta(db, llave);

      expect(await equipos(db), <String>[nombreEquipo]); // sigue abierta y viva
      await db.close();
      expect(enClaro(), isFalse); // en el disco ya no se lee nada

      // Con la llave se abre y trae los datos; con otra, no.
      final BaseDeDatos con = BaseDeDatos(
        NativeDatabase(File(ruta), setup: configurarLlave(hex)),
      );
      expect(await equipos(con), <String>[nombreEquipo]);
      await con.close();

      final String otra = LlaveDeDatos.hex(LlaveDeDatos.generar(Random(6)));
      final BaseDeDatos mala = BaseDeDatos(
        NativeDatabase(File(ruta), setup: configurarLlave(otra)),
      );
      await expectLater(equipos(mala), throwsA(anything));
      await mala.close();

      // Sin llave tampoco: el archivo no es una base de datos para SQLite.
      final BaseDeDatos sin = BaseDeDatos(NativeDatabase(File(ruta)));
      await expectLater(equipos(sin), throwsA(anything));
      await sin.close();
    },
  );

  test(
    'una base en claro con datos se cifra al abrirla con la llave',
    () async {
      final BaseDeDatos db = BaseDeDatos(NativeDatabase(File(ruta)));
      await crearEquipo(db);
      await db.close();
      expect(enClaro(), isTrue);

      prepararArchivoCifrado(ruta, hex);
      expect(enClaro(), isFalse);

      // Volver a prepararla (ya cifrada) no la daña, y con la llave abre.
      prepararArchivoCifrado(ruta, hex);
      final BaseDeDatos con = BaseDeDatos(
        NativeDatabase(File(ruta), setup: configurarLlave(hex)),
      );
      expect(await equipos(con), <String>[nombreEquipo]);
      await con.close();

      // Con otra llave se niega en vez de dejar abrir o recifrar.
      final String otra = LlaveDeDatos.hex(LlaveDeDatos.generar(Random(7)));
      expect(() => prepararArchivoCifrado(ruta, otra), throwsA(anything));
    },
  );

  test('la librería de esta compilación sabe cifrar', () async {
    // Si el pubspec dejara SQLite normal, la base quedaría en claro sin avisar.
    final BaseDeDatos db = BaseDeDatos(NativeDatabase.memory());
    addTearDown(db.close);
    final result = await db
        .customSelect('select sqlite3mc_version() as v')
        .getSingle();
    expect(result.read<String>('v'), isNotEmpty);
  });
}
