import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/abrir_base_de_datos.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/data/derivador_pbkdf2.dart';
import 'package:lineupiq/core/data/formato_respaldo.dart';
import 'package:lineupiq/core/data/llave_de_datos.dart';
import 'package:lineupiq/core/data/preferencia_archivo.dart';
import 'package:lineupiq/core/data/repositorio_autenticacion_local.dart';
import 'package:lineupiq/core/data/repositorio_equipo_drift.dart';
import 'package:lineupiq/core/data/repositorio_jugador_drift.dart';
import 'package:lineupiq/core/data/servicio_respaldo_local.dart';
import 'package:lineupiq/core/domain/acceso.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/core/domain/respaldo.dart';
import 'package:lineupiq/core/errors/falla.dart';
import 'package:path/path.dart' as p;

import '../../support/almacen_rapido_falso.dart';

/// El respaldo de punta a punta, con archivos de verdad y la librería de SQLite
/// que cifra: se hace en un "teléfono A" y se restaura en un "teléfono B".
void main() {
  // Varias conexiones al mismo archivo a propósito: así se comprueba lo que
  // quedó en el disco.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const String contrasena = 'clave-secreta-1';
  const String nombreEquipo = 'Halcones Secretos';
  late Directory raiz;

  setUp(() => raiz = Directory.systemTemp.createTempSync('lineupiq_respaldo_'));
  tearDown(() => raiz.deleteSync(recursive: true));

  /// Un teléfono: su carpeta, su archivo de cuenta, su base y su cuenta, con el
  /// servicio de respaldo armado sobre ellos.
  _Telefono telefono(String nombre, {AlmacenDeLlaveRapidaFalso? rapida}) {
    final Directory carpeta = Directory(p.join(raiz.path, nombre))
      ..createSync(recursive: true);
    final PreferenciaRepositorioArchivo acceso = PreferenciaRepositorioArchivo(
      () async => File(p.join(carpeta.path, 'acceso.json')),
    );
    final BaseDeDatos db = BaseDeDatos(
      NativeDatabase(File(p.join(carpeta.path, nombreArchivoBase))),
    );
    addTearDown(db.close);
    final RepositorioAutenticacionLocal cuenta = RepositorioAutenticacionLocal(
      acceso,
      const DerivadorPbkdf2Directo(),
      () => DateTime.utc(2026, 11, 26, 18),
      iteraciones: 2,
      iteracionesCodigo: 2,
      azar: Random(nombre.hashCode),
      cifrarBase: (List<int> llave) => cifrarBaseAbierta(db, llave),
      almacenRapida: rapida,
    );
    final ServicioRespaldoLocal servicio = ServicioRespaldoLocal(
      base: db,
      acceso: acceso,
      derivador: const DerivadorPbkdf2Directo(),
      ahora: () => DateTime.utc(2026, 11, 26, 18),
      carpetaDeBase: () async => carpeta,
      almacenRapida: rapida,
    );
    return _Telefono(carpeta, acceso, db, cuenta, servicio);
  }

  /// El teléfono A con cuenta, un equipo y un jugador. Devuelve también el
  /// código de recuperación.
  Future<(_Telefono, String)> conDatos() async {
    final _Telefono a = telefono('a');
    final String codigo = await a.cuenta.crearCuenta(
      usuario: 'Ana Pérez',
      contrasena: contrasena,
    );
    final Equipo equipo = await RepositorioEquipoDrift(
      a.db,
      () => 'equipo-1',
      DateTime.now,
    ).crear(nombre: nombreEquipo, tipoJuego: TipoJuego.slowpitch);
    await RepositorioJugadorDrift(
      a.db,
      () => 'jugador-1',
      DateTime.now,
    ).crear(equipoId: equipo.id, nombre: 'Luis', posicion: Posicion.shortstop);
    return (a, codigo);
  }

  /// Lo que hay en la base de [t] al abrirla con la llave de su cuenta.
  Future<List<String>> equiposDe(_Telefono t, String clave) async {
    final RepositorioAutenticacionLocal cuenta = RepositorioAutenticacionLocal(
      t.acceso,
      const DerivadorPbkdf2Directo(),
      () => DateTime.utc(2026, 11, 26, 18),
      iteraciones: 2,
    );
    await cuenta.iniciarSesion(clave);
    final List<int> llave = (await cuenta.esperarLlave())!;
    final BaseDeDatos db = BaseDeDatos(
      NativeDatabase(
        File(p.join(t.carpeta.path, nombreArchivoBase)),
        setup: configurarLlave(LlaveDeDatos.hex(llave)),
      ),
    );
    addTearDown(db.close);
    return <String>[
      for (final EquipoFila e in await db.select(db.equipos).get()) e.nombre,
    ];
  }

  Future<void> esperaMotivo(Future<Object?> futuro, MotivoRespaldo motivo) {
    return expectLater(
      futuro,
      throwsA(
        isA<FallaRespaldo>().having(
          (FallaRespaldo f) => f.motivo,
          'motivo',
          motivo,
        ),
      ),
    );
  }

  group('hacer el respaldo', () {
    test(
      'queda cifrado, trae el nombre con la fecha y no deja temporales',
      () async {
        final (_Telefono a, _) = await conDatos();

        final ArchivoRespaldo respaldo = await a.servicio.crear();

        expect(respaldo.nombre, 'lineupiq-respaldo-2026-11-26.lineupiq');
        expect(latin1.decode(respaldo.bytes), isNot(contains(nombreEquipo)));
        expect(
          latin1.decode(respaldo.bytes),
          isNot(contains('SQLite format 3')),
        );
        final ResumenRespaldo resumen = a.servicio.leer(respaldo.bytes);
        expect(resumen.usuario, 'Ana Pérez');
        expect(resumen.creadoEn, DateTime.utc(2026, 11, 26, 18));
        expect(
          a.carpeta.listSync().map((FileSystemEntity f) => p.basename(f.path)),
          isNot(contains('lineupiq.sqlite.respaldo')),
        );
      },
    );

    test('sin cuenta no hay nada que respaldar', () async {
      final _Telefono sinCuenta = telefono('vacio');

      await expectLater(sinCuenta.servicio.crear(), throwsA(isA<FallaRegla>()));
    });

    test('la base sigue funcionando después de respaldarla', () async {
      final (_Telefono a, _) = await conDatos();

      await a.servicio.crear();

      expect(
        (await a.db.select(a.db.equipos).get()).map((EquipoFila e) => e.nombre),
        <String>[nombreEquipo],
      );
    });
  });

  group('restaurar en otro teléfono', () {
    test('con la contraseña: los datos y la cuenta vuelven', () async {
      final (_Telefono a, _) = await conDatos();
      final ArchivoRespaldo respaldo = await a.servicio.crear();
      final _Telefono b = telefono('b');
      // Una instalación nueva ya abrió su base en claro (y vacía).
      await b.db.select(b.db.equipos).get();

      final SecretoDeRespaldo usado = await b.servicio.restaurar(
        respaldo.bytes,
        contrasena,
      );

      expect(usado, SecretoDeRespaldo.contrasena);
      expect(await equiposDe(b, contrasena), <String>[nombreEquipo]);
      // Y la cuenta de ahí en adelante es la del respaldo.
      final RepositorioAutenticacionLocal cuenta =
          RepositorioAutenticacionLocal(
            b.acceso,
            const DerivadorPbkdf2Directo(),
            DateTime.now,
            iteraciones: 2,
          );
      final EstadoAcceso estado = await cuenta.observarAcceso().first;
      expect(estado, isA<Bloqueada>());
      expect((estado as Bloqueada).usuario, 'Ana Pérez');
    });

    test('con el código de recuperación también', () async {
      final (_Telefono a, String codigo) = await conDatos();
      final ArchivoRespaldo respaldo = await a.servicio.crear();
      final _Telefono b = telefono('b');

      final SecretoDeRespaldo usado = await b.servicio.restaurar(
        respaldo.bytes,
        codigo.toLowerCase().replaceAll('-', ' '),
      );

      expect(usado, SecretoDeRespaldo.codigoDeRecuperacion);
      expect(await equiposDe(b, contrasena), <String>[nombreEquipo]);
    });

    test('una contraseña equivocada no toca nada', () async {
      final (_Telefono a, _) = await conDatos();
      final ArchivoRespaldo respaldo = await a.servicio.crear();
      final _Telefono b = telefono('b');
      await b.db.select(b.db.equipos).get();
      final int tamanoAntes = File(p.join(b.carpeta.path, nombreArchivoBase))
          .lengthSync();

      await esperaMotivo(
        b.servicio.restaurar(respaldo.bytes, 'otra-clave-distinta'),
        MotivoRespaldo.secretoIncorrecto,
      );
      await pumpEventQueue();

      expect(await b.acceso.obtener(clavePreferenciaUsuario), isNull);
      expect(
        File(p.join(b.carpeta.path, nombreArchivoBase)).lengthSync(),
        tamanoAntes,
      );
    });

    test('un teléfono que ya tiene cuenta no se restaura', () async {
      final (_Telefono a, _) = await conDatos();
      final ArchivoRespaldo respaldo = await a.servicio.crear();

      await esperaMotivo(
        a.servicio.restaurar(respaldo.bytes, contrasena),
        MotivoRespaldo.yaHayCuenta,
      );
    });

    test('un archivo que no es un respaldo se rechaza', () async {
      final _Telefono b = telefono('b');

      await esperaMotivo(
        b.servicio.restaurar(Uint8List.fromList(<int>[1, 2, 3]), contrasena),
        MotivoRespaldo.noEsRespaldo,
      );
    });

    test('un respaldo de un esquema más nuevo se rechaza', () async {
      final (_Telefono a, _) = await conDatos();
      final EncabezadoRespaldo real = FormatoRespaldo.decodificar(
        (await a.servicio.crear()).bytes,
      ).encabezado;
      final Uint8List base = Uint8List.fromList(<int>[9, 9, 9]);
      final Uint8List futuro = FormatoRespaldo.codificar(
        EncabezadoRespaldo(
          creadoEn: real.creadoEn,
          usuario: real.usuario,
          contrasena: real.contrasena,
          recuperacion: real.recuperacion,
          esquema: 99,
          sha256: FormatoRespaldo.huella(base),
        ),
        base,
      );
      final _Telefono b = telefono('b');

      await esperaMotivo(
        b.servicio.restaurar(futuro, contrasena),
        MotivoRespaldo.deVersionNueva,
      );
      expect(() => b.servicio.leer(futuro), throwsA(isA<FallaRespaldo>()));
    });

    test('una base sin cifrar dentro del respaldo no se acepta', () async {
      final (_Telefono a, _) = await conDatos();
      final EncabezadoRespaldo real = FormatoRespaldo.decodificar(
        (await a.servicio.crear()).bytes,
      ).encabezado;
      // Un archivo de SQLite normal (sin cifrar), con una firma correcta.
      final File enClaro = File(p.join(raiz.path, 'claro.sqlite'));
      final BaseDeDatos claro = BaseDeDatos(NativeDatabase(enClaro));
      await claro.select(claro.equipos).get();
      await claro.close();
      final Uint8List base = enClaro.readAsBytesSync();
      final Uint8List falso = FormatoRespaldo.codificar(
        EncabezadoRespaldo(
          creadoEn: real.creadoEn,
          usuario: real.usuario,
          contrasena: real.contrasena,
          recuperacion: real.recuperacion,
          esquema: real.esquema,
          sha256: FormatoRespaldo.huella(base),
        ),
        base,
      );
      final _Telefono b = telefono('b');

      await esperaMotivo(
        b.servicio.restaurar(falso, contrasena),
        MotivoRespaldo.danado,
      );
      await pumpEventQueue();

      expect(await b.acceso.obtener(clavePreferenciaUsuario), isNull);
    });

    test('la entrada rápida del teléfono anterior no se hereda', () async {
      final (_Telefono a, _) = await conDatos();
      final ArchivoRespaldo respaldo = await a.servicio.crear();
      final AlmacenDeLlaveRapidaFalso rapida = AlmacenDeLlaveRapidaFalso()
        ..guardada = List<int>.filled(32, 7);
      final _Telefono b = telefono('b', rapida: rapida);
      await b.acceso.guardar(clavePreferenciaRapida, '1');
      await b.acceso.guardar(clavePreferenciaFallos, '3');

      await b.servicio.restaurar(respaldo.bytes, contrasena);

      expect(rapida.guardada, isNull);
      expect(await b.acceso.obtener(clavePreferenciaRapida), isNull);
      expect(await b.acceso.obtener(clavePreferenciaFallos), isNull);
    });

    test(
      'lo que había en el teléfono nuevo se reemplaza, no se mezcla',
      () async {
        final (_Telefono a, _) = await conDatos();
        final ArchivoRespaldo respaldo = await a.servicio.crear();
        final _Telefono b = telefono('b');
        await RepositorioEquipoDrift(
          b.db,
          () => 'otro-equipo',
          DateTime.now,
        ).crear(
          nombre: 'Equipo viejo sin cuenta',
          tipoJuego: TipoJuego.fastpitch,
        );

        await b.servicio.restaurar(respaldo.bytes, contrasena);

        expect(await equiposDe(b, contrasena), <String>[nombreEquipo]);
      },
    );
  });
}

/// Un teléfono de la prueba: su carpeta, su archivo de cuenta, su base, su cuenta
/// y el servicio de respaldo armado sobre ellos.
final class _Telefono {
  _Telefono(this.carpeta, this.acceso, this.db, this.cuenta, this.servicio);

  final Directory carpeta;
  final PreferenciaRepositorioArchivo acceso;
  final BaseDeDatos db;
  final RepositorioAutenticacionLocal cuenta;
  final ServicioRespaldoLocal servicio;
}
