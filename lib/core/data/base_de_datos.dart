import 'package:drift/drift.dart';

part 'base_de_datos.g.dart';

/// Columnas comunes a todas las tablas. Las fechas son milisegundos UTC desde
/// la época. `eliminadoEn` es el borrado lógico.
mixin _Comunes on Table {
  TextColumn get id => text()();
  IntColumn get creadoEn => integer()();
  IntColumn get actualizadoEn => integer()();
  IntColumn get eliminadoEn => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('EquipoFila')
class Equipos extends Table with _Comunes {
  @override
  String get tableName => 'equipo';

  TextColumn get nombre => text().withLength(min: 1, max: 80)();
  TextColumn get tipoJuego => text()();
}

@DataClassName('JugadorFila')
@TableIndex(name: 'idx_jugador_equipo', columns: {#equipoId})
class Jugadores extends Table with _Comunes {
  @override
  String get tableName => 'jugador';

  TextColumn get equipoId => text().references(Equipos, #id)();
  TextColumn get nombre => text().withLength(min: 1, max: 80)();
  TextColumn get posicion => text()();
  IntColumn get numero => integer().nullable()();
}

@DataClassName('TemporadaFila')
class Temporadas extends Table with _Comunes {
  @override
  String get tableName => 'temporada';

  TextColumn get equipoId => text().references(Equipos, #id)();
  TextColumn get nombre => text().withLength(min: 1, max: 80)();
  BoolColumn get activa => boolean().withDefault(const Constant(false))();
}

@DataClassName('JuegoFila')
@TableIndex(name: 'idx_juego_equipo_fecha', columns: {#equipoId, #fechaHora})
class Juegos extends Table with _Comunes {
  @override
  String get tableName => 'juego';

  TextColumn get equipoId => text().references(Equipos, #id)();
  TextColumn get temporadaId => text().nullable().references(Temporadas, #id)();
  TextColumn get categoria => text()();
  TextColumn get tipoJuego => text()();
  TextColumn get rival => text().withLength(min: 1, max: 80)();
  IntColumn get fechaHora => integer()();
  TextColumn get lugar => text().nullable()();
  TextColumn get estado => text()();
  BoolColumn get somosLocales => boolean().withDefault(const Constant(true))();
  IntColumn get entradasProgramadas =>
      integer().withDefault(const Constant(7))();
  IntColumn get bateadoresEnOrden => integer().withDefault(const Constant(9))();
  IntColumn get iniciadoEn => integer().nullable()();
  IntColumn get finalizadoEn => integer().nullable()();
}

@DataClassName('AsistenciaFila')
class Asistencias extends Table with _Comunes {
  @override
  String get tableName => 'asistencia';

  TextColumn get juegoId => text().references(Juegos, #id)();
  TextColumn get jugadorId => text().references(Jugadores, #id)();
  BoolColumn get presente => boolean()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {juegoId, jugadorId},
  ];
}

@DataClassName('AlineacionFila')
class Alineaciones extends Table with _Comunes {
  @override
  String get tableName => 'alineacion';

  /// Relación 1 a 1 con el juego.
  TextColumn get juegoId => text().unique().references(Juegos, #id)();
}

@DataClassName('AlineacionJugadorFila')
class AlineacionJugadores extends Table with _Comunes {
  @override
  String get tableName => 'alineacion_jugador';

  TextColumn get alineacionId => text().references(Alineaciones, #id)();
  TextColumn get jugadorId => text().references(Jugadores, #id)();
  IntColumn get orden => integer()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {alineacionId, orden},
    {alineacionId, jugadorId},
  ];
}

@DataClassName('EventoTurnoFila')
@TableIndex(name: 'idx_evento_turno_juego', columns: {#juegoId})
@TableIndex(name: 'idx_evento_turno_jugador', columns: {#jugadorId})
class EventosTurno extends Table with _Comunes {
  @override
  String get tableName => 'evento_turno';

  TextColumn get juegoId => text().references(Juegos, #id)();
  IntColumn get secuencia => integer()();
  TextColumn get jugadorId => text().references(Jugadores, #id)();
  TextColumn get resultado => text()();
  IntColumn get entrada => integer()();
  TextColumn get mitad => text()();
  IntColumn get outsAntes => integer()();
  IntColumn get outsGenerados => integer()();
  IntColumn get carrerasAnotadas => integer()();
  IntColumn get carrerasImpulsadas => integer()();

  /// JSON: lista de {jugador_id, desde, hasta} con el destino de cada corredor
  /// (incluido el bateador y las correcciones manuales).
  TextColumn get movimientos => text()();
  IntColumn get marcaTiempo => integer()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {juegoId, secuencia},
  ];
}

@DataClassName('CarreraRivalFila')
class CarrerasRival extends Table with _Comunes {
  @override
  String get tableName => 'carrera_rival';

  TextColumn get juegoId => text().references(Juegos, #id)();
  IntColumn get entrada => integer()();
  IntColumn get carreras => integer()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {juegoId, entrada},
  ];
}

@DataClassName('PreferenciaFila')
class Preferencias extends Table {
  @override
  String get tableName => 'preferencia';

  TextColumn get clave => text()();
  TextColumn get valor => text()();
  IntColumn get actualizadoEn => integer()();

  @override
  Set<Column<Object>> get primaryKey => {clave};
}

@DriftDatabase(
  tables: [
    Equipos,
    Jugadores,
    Temporadas,
    Juegos,
    Asistencias,
    Alineaciones,
    AlineacionJugadores,
    EventosTurno,
    CarrerasRival,
    Preferencias,
  ],
)
class BaseDeDatos extends _$BaseDeDatos {
  BaseDeDatos(super.e);

  /// Versión del esquema. Cada cambio de tablas sube este número, añade un
  /// paso en [migration] y un volcado nuevo en `drift_schemas/`.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) => m.createAll(),
    beforeOpen: (OpeningDetails details) async {
      // SQLite no aplica llaves foráneas si no se piden.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
