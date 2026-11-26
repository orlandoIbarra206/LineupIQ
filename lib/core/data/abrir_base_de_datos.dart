import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/common.dart' show CommonDatabase;
import 'package:sqlite3/sqlite3.dart';

import 'base_de_datos.dart';
import 'llave_de_datos.dart';

/// Nombre del archivo de la base de datos en la carpeta de documentos de la app.
const String nombreArchivoBase = 'lineupiq.sqlite';

/// Abre la base de datos real (archivo SQLite **cifrado** en el teléfono).
///
/// La base no se abre hasta tener la llave: si ya hay cuenta, la primera
/// consulta espera a que la contraseña la desbloquee ([LlaveDeBase]). Sin
/// cuenta (primer uso) se abre en claro y se cifra al crear la cuenta, ver
/// [cifrarBaseAbierta]. Las pruebas usan `BaseDeDatos(NativeDatabase.memory())`.
BaseDeDatos abrirBaseDeDatos(LlaveDeBase llave) => BaseDeDatos(
  LazyDatabase(() async {
    final List<int>? clave = await llave.esperarLlave();
    final Directory carpeta = await getApplicationDocumentsDirectory();
    final String ruta = p.join(carpeta.path, nombreArchivoBase);
    if (clave == null) {
      return driftDatabase(
        name: 'lineupiq',
        native: DriftNativeOptions(databasePath: () async => ruta),
      );
    }
    final String hex = LlaveDeDatos.hex(clave);
    prepararArchivoCifrado(ruta, hex);
    return driftDatabase(
      name: 'lineupiq',
      native: DriftNativeOptions(
        databasePath: () async => ruta,
        setup: configurarLlave(hex),
      ),
    );
  }),
);

/// Cifra la base de datos **que ya está abierta en claro** con [llave], en su
/// sitio y sin cerrarla. Falla (en vez de dejar la base sin cifrar sin avisar)
/// si la librería de SQLite de esta compilación no sabe cifrar.
Future<void> cifrarBaseAbierta(GeneratedDatabase db, List<int> llave) async {
  await db.customSelect('select sqlite3mc_version() as v').get();
  await db.customStatement("PRAGMA hexrekey = '${LlaveDeDatos.hex(llave)}'");
}

/// Deja el archivo listo para abrirlo con [hex]: si está en claro (la app se
/// cerró entre guardar la llave y cifrarlo, o es una base de antes del cifrado)
/// lo cifra; si ya está cifrado comprueba que la llave lo abre. Lanza una
/// [SqliteException] si la llave no corresponde.
void prepararArchivoCifrado(String ruta, String hex) {
  final File archivo = File(ruta);
  if (!archivo.existsSync() || archivo.lengthSync() == 0) return;
  _exigirCifrado();
  final Database db = sqlite3.open(ruta);
  try {
    bool enClaro = true;
    try {
      db.select('select count(*) from sqlite_master');
    } on SqliteException {
      enClaro = false;
    }
    if (enClaro) {
      db.execute("PRAGMA hexrekey = '$hex'");
    } else {
      db.execute("PRAGMA hexkey = '$hex'");
      db.select('select count(*) from sqlite_master');
    }
  } finally {
    db.close();
  }
}

/// Comprueba que el archivo [ruta] sea una base **cifrada** que [hex] abre y
/// devuelve la versión de su esquema. Lanza una [SqliteException] si la llave no
/// la abre o si el archivo no está cifrado (una base en claro no pasa).
int versionDeEsquemaCifrada(String ruta, String hex) {
  _exigirCifrado();
  final Database db = sqlite3.open(ruta, mode: OpenMode.readOnly);
  try {
    db.execute("PRAGMA hexkey = '$hex'");
    db.select('select count(*) from sqlite_master');
    return db.select('PRAGMA user_version').first.values.first! as int;
  } finally {
    db.close();
  }
}

/// Lo que corre al abrir la conexión (en su propio hilo): poner la llave y
/// comprobar que abre la base. Es una función aparte para que lo que viaja al
/// otro hilo sea solo el texto de la llave.
void Function(CommonDatabase) configurarLlave(String hex) =>
    (CommonDatabase db) {
      _exigirCifrado();
      db.execute("PRAGMA hexkey = '$hex'");
      db.select('select count(*) from sqlite_master');
    };

/// Con SQLite normal `PRAGMA hexkey` no hace nada y la base quedaría en claro
/// sin avisar: si no es SQLite3 Multiple Ciphers, se detiene todo. Se pregunta
/// en una base en memoria porque, en una cifrada y sin llave todavía, ni
/// siquiera se puede preparar una consulta.
void _exigirCifrado() {
  final Database sonda = sqlite3.openInMemory();
  try {
    sonda.select('select sqlite3mc_version()');
  } on SqliteException {
    throw StateError(
      'Esta compilación de SQLite no cifra: falta `source: sqlite3mc` en '
      '`hooks.user_defines.sqlite3` del pubspec.yaml',
    );
  } finally {
    sonda.close();
  }
}
