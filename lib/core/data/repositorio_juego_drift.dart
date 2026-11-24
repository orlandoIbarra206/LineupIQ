import 'package:drift/drift.dart';

import '../domain/entidades.dart';
import '../domain/enums.dart';
import '../domain/repositorios.dart';
import '../errors/falla.dart';
import 'base_de_datos.dart';
import 'convertidores.dart';

class RepositorioJuegoDrift implements JuegoRepositorio {
  RepositorioJuegoDrift(this._db, this._nuevoId, this._ahora);

  final BaseDeDatos _db;
  final IdGenerador _nuevoId;
  final Reloj _ahora;

  Future<JuegoFila> _fila(String juegoId) async {
    final JuegoFila? fila =
        await (_db.select(_db.juegos)..where(
              ($JuegosTable t) => t.id.equals(juegoId) & t.eliminadoEn.isNull(),
            ))
            .getSingleOrNull();
    if (fila == null) throw FallaNoEncontrado('Juego $juegoId no existe');
    return fila;
  }

  void _validar({
    required String rival,
    required int entradas,
    required int bateadores,
  }) {
    if (rival.trim().isEmpty) {
      throw const FallaValidacion('rival', 'El nombre del rival está vacío');
    }
    if (rival.trim().length > 80) {
      throw const FallaValidacion('rival', 'El rival pasa de 80 caracteres');
    }
    if (entradas < 1 || entradas > 20) {
      throw const FallaValidacion('entradas', 'Entradas fuera de 1 a 20');
    }
    if (bateadores < 1 || bateadores > 30) {
      throw const FallaValidacion('bateadores', 'Bateadores fuera de 1 a 30');
    }
  }

  @override
  Stream<List<Juego>> observarPorEquipo(String equipoId) {
    final SimpleSelectStatement<$JuegosTable, JuegoFila> consulta =
        _db.select(_db.juegos)
          ..where(
            ($JuegosTable t) =>
                t.equipoId.equals(equipoId) & t.eliminadoEn.isNull(),
          )
          ..orderBy([($JuegosTable t) => OrderingTerm.desc(t.fechaHora)]);
    return consulta.watch().map(
      (List<JuegoFila> filas) => filas.map(juegoDeFila).toList(),
    );
  }

  @override
  Stream<Juego?> observar(String juegoId) {
    final SimpleSelectStatement<$JuegosTable, JuegoFila> consulta = _db.select(
      _db.juegos,
    )..where(($JuegosTable t) => t.id.equals(juegoId) & t.eliminadoEn.isNull());
    return consulta.watchSingleOrNull().map(
      (JuegoFila? f) => f == null ? null : juegoDeFila(f),
    );
  }

  @override
  Future<Juego> obtener(String juegoId) async =>
      juegoDeFila(await _fila(juegoId));

  @override
  Future<Juego> crear(NuevoJuego datos) async {
    _validar(
      rival: datos.rival,
      entradas: datos.entradasProgramadas,
      bateadores: datos.bateadoresEnOrden,
    );
    final int ahora = aMilisegundos(_ahora());
    final String id = _nuevoId();
    try {
      await _db
          .into(_db.juegos)
          .insert(
            JuegosCompanion.insert(
              id: id,
              creadoEn: ahora,
              actualizadoEn: ahora,
              equipoId: datos.equipoId,
              temporadaId: Value(datos.temporadaId),
              categoria: datos.categoria.codigo,
              tipoJuego: datos.tipoJuego.codigo,
              rival: datos.rival.trim(),
              fechaHora: aMilisegundos(datos.fechaHora),
              lugar: Value(datos.lugar),
              estado: EstadoJuego.programado.codigo,
              somosLocales: Value(datos.somosLocales),
              entradasProgramadas: Value(datos.entradasProgramadas),
              bateadoresEnOrden: Value(datos.bateadoresEnOrden),
            ),
          );
    } on Object catch (e) {
      throw FallaDatos('No se pudo guardar el juego: $e');
    }
    return obtener(id);
  }

  @override
  Future<void> actualizar(Juego juego) async {
    _validar(
      rival: juego.rival,
      entradas: juego.entradasProgramadas,
      bateadores: juego.bateadoresEnOrden,
    );
    await _db.transaction(() async {
      final JuegoFila actual = await _fila(juego.id);
      if (EstadoJuego.deCodigo(actual.estado) != EstadoJuego.programado) {
        throw const FallaRegla('Solo se edita un juego programado');
      }
      await (_db.update(
        _db.juegos,
      )..where(($JuegosTable t) => t.id.equals(juego.id))).write(
        JuegosCompanion(
          temporadaId: Value(juego.temporadaId),
          categoria: Value(juego.categoria.codigo),
          tipoJuego: Value(juego.tipoJuego.codigo),
          rival: Value(juego.rival.trim()),
          fechaHora: Value(aMilisegundos(juego.fechaHora)),
          lugar: Value(juego.lugar),
          somosLocales: Value(juego.somosLocales),
          entradasProgramadas: Value(juego.entradasProgramadas),
          bateadoresEnOrden: Value(juego.bateadoresEnOrden),
          actualizadoEn: Value(aMilisegundos(_ahora())),
        ),
      );
    });
  }

  @override
  Future<Juego> cambiarEstado(String juegoId, EstadoJuego destino) async {
    await _db.transaction(() async {
      final JuegoFila actual = await _fila(juegoId);
      final EstadoJuego origen = EstadoJuego.deCodigo(actual.estado);
      if (!origen.puedePasarA(destino)) {
        throw FallaRegla(
          'No se puede pasar de ${origen.codigo} a ${destino.codigo}',
        );
      }
      final int ahora = aMilisegundos(_ahora());
      await (_db.update(
        _db.juegos,
      )..where(($JuegosTable t) => t.id.equals(juegoId))).write(
        JuegosCompanion(
          estado: Value(destino.codigo),
          iniciadoEn: destino == EstadoJuego.enCurso
              ? Value(ahora)
              : const Value.absent(),
          finalizadoEn: destino == EstadoJuego.finalizado
              ? Value(ahora)
              : const Value.absent(),
          actualizadoEn: Value(ahora),
        ),
      );
    });
    return obtener(juegoId);
  }

  @override
  Future<Map<String, bool>> obtenerAsistencia(String juegoId) async {
    final List<AsistenciaFila> filas =
        await (_db.select(_db.asistencias)..where(
              ($AsistenciasTable t) =>
                  t.juegoId.equals(juegoId) & t.eliminadoEn.isNull(),
            ))
            .get();
    return <String, bool>{
      for (final AsistenciaFila f in filas) f.jugadorId: f.presente,
    };
  }

  @override
  Future<void> guardarAsistencia(
    String juegoId,
    Map<String, bool> presencia,
  ) async {
    await _db.transaction(() async {
      await _fila(juegoId);
      final int ahora = aMilisegundos(_ahora());
      for (final MapEntry<String, bool> e in presencia.entries) {
        await _db
            .into(_db.asistencias)
            .insert(
              AsistenciasCompanion.insert(
                id: _nuevoId(),
                creadoEn: ahora,
                actualizadoEn: ahora,
                juegoId: juegoId,
                jugadorId: e.key,
                presente: e.value,
              ),
              onConflict: DoUpdate(
                (_) => AsistenciasCompanion(
                  presente: Value(e.value),
                  actualizadoEn: Value(ahora),
                ),
                target: <Column<Object>>[
                  _db.asistencias.juegoId,
                  _db.asistencias.jugadorId,
                ],
              ),
            );
      }
    });
  }

  @override
  Future<Juego> programar(
    NuevoJuego datos, {
    required Map<String, bool> asistencia,
    required List<String> orden,
  }) {
    return _db.transaction(() async {
      final Juego juego = await crear(datos);
      await _planificar(juego.id, asistencia, orden);
      return obtener(juego.id);
    });
  }

  @override
  Future<void> reprogramar(
    Juego juego, {
    required Map<String, bool> asistencia,
    required List<String> orden,
  }) {
    return _db.transaction(() async {
      await actualizar(juego);
      await _planificar(juego.id, asistencia, orden);
    });
  }

  /// Guarda la asistencia y el orden al bat juntos. El orden solo puede
  /// incluir a quienes asisten. Cualquier fallo deshace toda la operación.
  Future<void> _planificar(
    String juegoId,
    Map<String, bool> asistencia,
    List<String> orden,
  ) async {
    for (final String id in orden) {
      if (asistencia[id] != true) {
        throw const FallaValidacion(
          'orden',
          'El orden al bat incluye a un jugador que no asiste',
        );
      }
    }
    try {
      await guardarAsistencia(juegoId, asistencia);
      await guardarAlineacion(juegoId, orden);
    } on Falla {
      rethrow;
    } on Object catch (e) {
      throw FallaDatos('No se pudo guardar la asistencia y el orden: $e');
    }
  }

  @override
  Future<Alineacion?> obtenerAlineacion(String juegoId) async {
    final AlineacionFila? cab =
        await (_db.select(_db.alineaciones)..where(
              ($AlineacionesTable t) =>
                  t.juegoId.equals(juegoId) & t.eliminadoEn.isNull(),
            ))
            .getSingleOrNull();
    if (cab == null) return null;
    final List<AlineacionJugadorFila> filas =
        await (_db.select(_db.alineacionJugadores)
              ..where(
                ($AlineacionJugadoresTable t) => t.alineacionId.equals(cab.id),
              )
              ..orderBy([
                ($AlineacionJugadoresTable t) => OrderingTerm.asc(t.orden),
              ]))
            .get();
    return Alineacion(
      id: cab.id,
      juegoId: juegoId,
      jugadorIds: <String>[
        for (final AlineacionJugadorFila f in filas) f.jugadorId,
      ],
    );
  }

  @override
  Future<Alineacion> guardarAlineacion(
    String juegoId,
    List<String> jugadorIds,
  ) async {
    if (jugadorIds.toSet().length != jugadorIds.length) {
      throw const FallaValidacion('orden', 'Un jugador aparece dos veces');
    }
    return _db.transaction(() async {
      final JuegoFila juego = await _fila(juegoId);
      if (jugadorIds.length > juego.bateadoresEnOrden) {
        throw FallaValidacion(
          'orden',
          'El orden admite ${juego.bateadoresEnOrden} bateadores',
        );
      }
      final int ahora = aMilisegundos(_ahora());
      AlineacionFila? cab =
          await (_db.select(_db.alineaciones)
                ..where(($AlineacionesTable t) => t.juegoId.equals(juegoId)))
              .getSingleOrNull();
      if (cab == null) {
        final String id = _nuevoId();
        await _db
            .into(_db.alineaciones)
            .insert(
              AlineacionesCompanion.insert(
                id: id,
                creadoEn: ahora,
                actualizadoEn: ahora,
                juegoId: juegoId,
              ),
            );
        cab = await (_db.select(
          _db.alineaciones,
        )..where(($AlineacionesTable t) => t.id.equals(id))).getSingle();
      } else {
        await (_db.update(_db.alineaciones)
              ..where(($AlineacionesTable t) => t.id.equals(cab!.id)))
            .write(AlineacionesCompanion(actualizadoEn: Value(ahora)));
      }
      // El orden se reemplaza completo: las filas de unión se borran de verdad
      // (no tienen historia propia que conservar).
      await (_db.delete(_db.alineacionJugadores)..where(
            ($AlineacionJugadoresTable t) => t.alineacionId.equals(cab!.id),
          ))
          .go();
      for (int i = 0; i < jugadorIds.length; i++) {
        await _db
            .into(_db.alineacionJugadores)
            .insert(
              AlineacionJugadoresCompanion.insert(
                id: _nuevoId(),
                creadoEn: ahora,
                actualizadoEn: ahora,
                alineacionId: cab.id,
                jugadorId: jugadorIds[i],
                orden: i + 1,
              ),
            );
      }
      return Alineacion(id: cab.id, juegoId: juegoId, jugadorIds: jugadorIds);
    });
  }
}
