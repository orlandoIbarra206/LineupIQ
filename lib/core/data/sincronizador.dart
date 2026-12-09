import 'package:drift/drift.dart';

import '../domain/nube.dart';
import '../domain/repositorios.dart';
import 'base_de_datos.dart';

/// Copia la base del teléfono a la nube y, en un teléfono nuevo, la baja.
///
/// La base local sigue mandando (se puede anotar sin señal). Sube **solo lo que
/// cambió** desde la última vez: cada fila tiene su fecha de actualización y se
/// recuerda, por colección, hasta cuál se subió. Los borrados son lógicos
/// (`eliminadoEn`), así que viajan como un cambio más. El orden al bat se guarda
/// entero dentro del documento de la alineación, porque sus filas sí se borran
/// al reordenar.
class Sincronizador {
  Sincronizador(this._db, this._nube, this._preferencias);

  final BaseDeDatos _db;
  final AlmacenNube _nube;

  /// Dónde se recuerda hasta dónde se subió (dentro de la base del teléfono).
  final PreferenciaRepositorio _preferencias;

  /// Colecciones de la nube, en el orden en que se pueden insertar de vuelta
  /// (primero lo que otras filas referencian).
  static const List<String> colecciones = <String>[
    'equipos',
    'temporadas',
    'jugadores',
    'juegos',
    'asistencias',
    'alineaciones',
    'turnos',
    'carrerasRival',
  ];

  static String _marca(String coleccion) => 'nube.subido.$coleccion';

  /// Las tablas cuyos cambios hay que subir.
  Iterable<TableInfo<Table, Object?>> get tablas => <TableInfo<Table, Object?>>[
    _db.equipos,
    _db.temporadas,
    _db.jugadores,
    _db.juegos,
    _db.asistencias,
    _db.alineaciones,
    _db.alineacionJugadores,
    _db.eventosTurno,
    _db.carrerasRival,
  ];

  Future<int> _hasta(String coleccion) async =>
      int.tryParse(await _preferencias.obtener(_marca(coleccion)) ?? '') ?? 0;

  /// Sube lo que cambió. Devuelve cuántos documentos escribió. Si falla, no
  /// avanza la marca y lo reintentará la próxima vez.
  Future<int> subir() async {
    final List<DocumentoNube> documentos = <DocumentoNube>[];
    final Map<String, int> marcas = <String, int>{};

    Future<void> juntar<T>(
      String coleccion,
      Future<List<T>> filas,
      ({String id, int actualizado, Map<String, dynamic> json}) Function(T) de,
    ) async {
      final int desde = await _hasta(coleccion);
      for (final T fila in await filas) {
        final ({String id, int actualizado, Map<String, dynamic> json}) d = de(
          fila,
        );
        if (d.actualizado <= desde) continue;
        documentos.add(DocumentoNube(coleccion, d.id, d.json));
        if (d.actualizado > (marcas[coleccion] ?? desde)) {
          marcas[coleccion] = d.actualizado;
        }
      }
    }

    await juntar<EquipoFila>(
      'equipos',
      _db.select(_db.equipos).get(),
      (EquipoFila f) =>
          (id: f.id, actualizado: f.actualizadoEn, json: f.toJson()),
    );
    await juntar<TemporadaFila>(
      'temporadas',
      _db.select(_db.temporadas).get(),
      (TemporadaFila f) =>
          (id: f.id, actualizado: f.actualizadoEn, json: f.toJson()),
    );
    await juntar<JugadorFila>(
      'jugadores',
      _db.select(_db.jugadores).get(),
      (JugadorFila f) =>
          (id: f.id, actualizado: f.actualizadoEn, json: f.toJson()),
    );
    await juntar<JuegoFila>(
      'juegos',
      _db.select(_db.juegos).get(),
      (JuegoFila f) =>
          (id: f.id, actualizado: f.actualizadoEn, json: f.toJson()),
    );
    await juntar<AsistenciaFila>(
      'asistencias',
      _db.select(_db.asistencias).get(),
      (AsistenciaFila f) =>
          (id: f.id, actualizado: f.actualizadoEn, json: f.toJson()),
    );
    final Map<String, List<AlineacionJugadorFila>> orden =
        <String, List<AlineacionJugadorFila>>{};
    for (final AlineacionJugadorFila f
        in await (_db.select(_db.alineacionJugadores)
              ..orderBy(<OrderClauseGenerator<$AlineacionJugadoresTable>>[
                ($AlineacionJugadoresTable t) =>
                    OrderingTerm(expression: t.orden),
              ]))
            .get()) {
      orden.putIfAbsent(f.alineacionId, () => <AlineacionJugadorFila>[]).add(f);
    }
    await juntar<AlineacionFila>(
      'alineaciones',
      _db.select(_db.alineaciones).get(),
      (AlineacionFila f) => (
        id: f.id,
        actualizado: f.actualizadoEn,
        json: <String, dynamic>{
          ...f.toJson(),
          'jugadores': <Map<String, dynamic>>[
            for (final AlineacionJugadorFila j
                in orden[f.id] ?? <AlineacionJugadorFila>[])
              j.toJson(),
          ],
        },
      ),
    );
    await juntar<EventoTurnoFila>(
      'turnos',
      _db.select(_db.eventosTurno).get(),
      (EventoTurnoFila f) =>
          (id: f.id, actualizado: f.actualizadoEn, json: f.toJson()),
    );
    await juntar<CarreraRivalFila>(
      'carrerasRival',
      _db.select(_db.carrerasRival).get(),
      (CarreraRivalFila f) =>
          (id: f.id, actualizado: f.actualizadoEn, json: f.toJson()),
    );

    if (documentos.isEmpty) return 0;
    await _nube.escribir(documentos);
    for (final MapEntry<String, int> m in marcas.entries) {
      await _preferencias.guardar(_marca(m.key), '${m.value}');
    }
    return documentos.length;
  }

  /// Baja todo lo de la nube a la base del teléfono. Pensado para una
  /// instalación nueva (base vacía). Devuelve `false` si la cuenta no tenía
  /// datos todavía.
  Future<bool> descargar() async {
    final Map<String, List<Map<String, Object?>>> todo = await _nube.leerTodo();
    if (todo.values.every((List<Map<String, Object?>> l) => l.isEmpty)) {
      return false;
    }
    Iterable<Map<String, dynamic>> de(String coleccion) =>
        <Map<String, dynamic>>[
          for (final Map<String, Object?> m
              in todo[coleccion] ?? <Map<String, Object?>>[])
            Map<String, dynamic>.from(m),
        ];

    final Map<String, int> marcas = <String, int>{};
    void anotar(String coleccion, int actualizado) {
      if (actualizado > (marcas[coleccion] ?? 0)) {
        marcas[coleccion] = actualizado;
      }
    }

    await _db.transaction(() async {
      for (final Map<String, dynamic> m in de('equipos')) {
        final EquipoFila f = EquipoFila.fromJson(m);
        await _db.into(_db.equipos).insertOnConflictUpdate(f);
        anotar('equipos', f.actualizadoEn);
      }
      for (final Map<String, dynamic> m in de('temporadas')) {
        final TemporadaFila f = TemporadaFila.fromJson(m);
        await _db.into(_db.temporadas).insertOnConflictUpdate(f);
        anotar('temporadas', f.actualizadoEn);
      }
      for (final Map<String, dynamic> m in de('jugadores')) {
        final JugadorFila f = JugadorFila.fromJson(m);
        await _db.into(_db.jugadores).insertOnConflictUpdate(f);
        anotar('jugadores', f.actualizadoEn);
      }
      for (final Map<String, dynamic> m in de('juegos')) {
        final JuegoFila f = JuegoFila.fromJson(m);
        await _db.into(_db.juegos).insertOnConflictUpdate(f);
        anotar('juegos', f.actualizadoEn);
      }
      for (final Map<String, dynamic> m in de('asistencias')) {
        final AsistenciaFila f = AsistenciaFila.fromJson(m);
        await _db.into(_db.asistencias).insertOnConflictUpdate(f);
        anotar('asistencias', f.actualizadoEn);
      }
      for (final Map<String, dynamic> m in de('alineaciones')) {
        final AlineacionFila f = AlineacionFila.fromJson(m);
        await _db.into(_db.alineaciones).insertOnConflictUpdate(f);
        anotar('alineaciones', f.actualizadoEn);
        for (final Object? j
            in (m['jugadores'] as List<Object?>? ?? const [])) {
          await _db
              .into(_db.alineacionJugadores)
              .insertOnConflictUpdate(
                AlineacionJugadorFila.fromJson(
                  Map<String, dynamic>.from(j! as Map<Object?, Object?>),
                ),
              );
        }
      }
      for (final Map<String, dynamic> m in de('turnos')) {
        final EventoTurnoFila f = EventoTurnoFila.fromJson(m);
        await _db.into(_db.eventosTurno).insertOnConflictUpdate(f);
        anotar('turnos', f.actualizadoEn);
      }
      for (final Map<String, dynamic> m in de('carrerasRival')) {
        final CarreraRivalFila f = CarreraRivalFila.fromJson(m);
        await _db.into(_db.carrerasRival).insertOnConflictUpdate(f);
        anotar('carrerasRival', f.actualizadoEn);
      }
      // Lo recién bajado no hay que volver a subirlo.
      for (final MapEntry<String, int> m in marcas.entries) {
        await _preferencias.guardar(_marca(m.key), '${m.value}');
      }
    });
    return true;
  }

  /// Olvida lo subido: la próxima vez se sube todo (al conectar con la nube una
  /// cuenta que ya tenía datos en el teléfono).
  Future<void> olvidarMarcas() async {
    for (final String coleccion in colecciones) {
      await _preferencias.eliminar(_marca(coleccion));
    }
  }
}
