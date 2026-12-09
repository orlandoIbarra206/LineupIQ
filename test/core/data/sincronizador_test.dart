import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/data/repositorio_equipo_drift.dart';
import 'package:lineupiq/core/data/repositorio_evento_drift.dart';
import 'package:lineupiq/core/data/repositorio_juego_drift.dart';
import 'package:lineupiq/core/data/repositorio_jugador_drift.dart';
import 'package:lineupiq/core/data/repositorio_preferencia_drift.dart';
import 'package:lineupiq/core/data/sincronizador.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/core/errors/falla.dart';
import 'package:lineupiq/features/captura/domain/jugada.dart';
import 'package:lineupiq/features/captura/domain/maquina_juego.dart';
import 'package:lineupiq/features/captura/domain/situacion_juego.dart';

import '../../support/nube_falsa.dart';

/// La copia en la nube de ida y vuelta, con bases reales en memoria.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late BaseDeDatos telefonoA;
  late AlmacenNubeFalso nube;
  int reloj = 0;
  int ids = 0;

  DateTime ahora() => DateTime.utc(2026, 6, 1).add(Duration(seconds: ++reloj));
  String nuevoId() => 'id-${++ids}';

  setUp(() {
    telefonoA = BaseDeDatos(NativeDatabase.memory());
    nube = AlmacenNubeFalso();
  });
  tearDown(() => telefonoA.close());

  Sincronizador sincronizador(BaseDeDatos db) =>
      Sincronizador(db, nube, RepositorioPreferenciaDrift(db, ahora));

  /// Un equipo con un jugador, un juego con orden y asistencia, dos turnos (uno
  /// deshecho) y carreras del rival.
  Future<Juego> sembrar(BaseDeDatos db) async {
    final Equipo equipo = await RepositorioEquipoDrift(
      db,
      nuevoId,
      ahora,
    ).crear(nombre: 'Halcones', tipoJuego: TipoJuego.slowpitch);
    final Jugador luis = await RepositorioJugadorDrift(
      db,
      nuevoId,
      ahora,
    ).crear(equipoId: equipo.id, nombre: 'Luis', posicion: Posicion.pitcher);
    final RepositorioJuegoDrift juegos = RepositorioJuegoDrift(
      db,
      nuevoId,
      ahora,
    );
    Juego juego = await juegos.programar(
      NuevoJuego(
        equipoId: equipo.id,
        categoria: CategoriaJuego.temporada,
        tipoJuego: TipoJuego.slowpitch,
        rival: 'Tigres',
        fechaHora: DateTime.utc(2026, 6, 6, 18),
      ),
      asistencia: <String, bool>{luis.id: true},
      orden: <String>[luis.id],
    );
    juego = await juegos.cambiarEstado(juego.id, EstadoJuego.enCurso);
    final RepositorioEventoDrift eventos = RepositorioEventoDrift(
      db,
      nuevoId,
      ahora,
    );
    SituacionJuego situacion = const SituacionJuego();
    for (final TipoResultado r in <TipoResultado>[
      TipoResultado.homerun,
      TipoResultado.ponche,
    ]) {
      final Jugada jugada = MaquinaJuego.resolver(situacion, r, luis.id);
      await eventos.agregar(
        MaquinaJuego.construirEvento(
          juegoId: juego.id,
          mitad: juego.nuestraMitad,
          situacion: situacion,
          jugada: jugada,
        ),
      );
      situacion = MaquinaJuego.aplicar(situacion, jugada);
    }
    await eventos.deshacerUltimo(juego.id);
    await eventos.establecerCarrerasRival(juego.id, 1, 2);
    return juego;
  }

  Future<Map<String, List<Object?>>> foto(BaseDeDatos db) async =>
      <String, List<Object?>>{
        'equipos': await db.select(db.equipos).get(),
        'jugadores': await db.select(db.jugadores).get(),
        'juegos': await db.select(db.juegos).get(),
        'asistencias': await db.select(db.asistencias).get(),
        'alineaciones': await db.select(db.alineaciones).get(),
        'orden': await db.select(db.alineacionJugadores).get(),
        'turnos': await db.select(db.eventosTurno).get(),
        'rival': await db.select(db.carrerasRival).get(),
      };

  test('lo que sube un teléfono vuelve igual en otro', () async {
    await sembrar(telefonoA);
    await sincronizador(telefonoA).subir();
    final BaseDeDatos telefonoB = BaseDeDatos(NativeDatabase.memory());
    addTearDown(telefonoB.close);

    final bool habia = await sincronizador(telefonoB).descargar();

    expect(habia, isTrue);
    expect(await foto(telefonoB), await foto(telefonoA));
    // Y no vuelve a subir lo que acaba de bajar.
    expect(await sincronizador(telefonoB).subir(), 0);
  });

  test('la segunda vez solo sube lo que cambió', () async {
    final Juego juego = await sembrar(telefonoA);
    final Sincronizador s = sincronizador(telefonoA);
    expect(await s.subir(), greaterThan(0));
    expect(await s.subir(), 0);

    await RepositorioEventoDrift(
      telefonoA,
      nuevoId,
      ahora,
    ).establecerCarrerasRival(juego.id, 2, 1);

    expect(await s.subir(), 1);
    expect(nube.datos['carrerasRival'], hasLength(2));
  });

  test('si la nube falla, lo reintenta la próxima vez', () async {
    await sembrar(telefonoA);
    final Sincronizador s = sincronizador(telefonoA);
    nube.falla = const FallaNube(MotivoNube.sinInternet, 'sin señal');
    await expectLater(s.subir(), throwsA(isA<FallaNube>()));

    nube.falla = null;

    expect(await s.subir(), greaterThan(0));
    expect(nube.datos['equipos'], hasLength(1));
  });

  test('una cuenta sin datos no descarga nada', () async {
    expect(await sincronizador(telefonoA).descargar(), isFalse);
  });
}
