import 'package:drift/drift.dart';

import '../domain/entidades.dart';
import '../domain/enums.dart';
import '../domain/repositorios.dart';
import '../errors/falla.dart';
import 'base_de_datos.dart';
import 'convertidores.dart';

class RepositorioJugadorDrift implements JugadorRepositorio {
  RepositorioJugadorDrift(this._db, this._nuevoId, this._ahora);

  final BaseDeDatos _db;
  final IdGenerador _nuevoId;
  final Reloj _ahora;

  @override
  Stream<List<Jugador>> observarPorEquipo(String equipoId) {
    final SimpleSelectStatement<$JugadoresTable, JugadorFila> consulta =
        _db.select(_db.jugadores)
          ..where(
            ($JugadoresTable t) =>
                t.equipoId.equals(equipoId) & t.eliminadoEn.isNull(),
          )
          ..orderBy([($JugadoresTable t) => OrderingTerm.asc(t.nombre)]);
    return consulta.watch().map(
      (List<JugadorFila> filas) => filas.map(jugadorDeFila).toList(),
    );
  }

  @override
  Stream<List<Jugador>> observarTodosPorEquipo(String equipoId) {
    final SimpleSelectStatement<$JugadoresTable, JugadorFila> consulta =
        _db.select(_db.jugadores)
          ..where(($JugadoresTable t) => t.equipoId.equals(equipoId))
          ..orderBy([($JugadoresTable t) => OrderingTerm.asc(t.nombre)]);
    return consulta.watch().map(
      (List<JugadorFila> filas) => filas.map(jugadorDeFila).toList(),
    );
  }

  @override
  Future<Jugador> obtener(String jugadorId) async {
    final JugadorFila? fila =
        await (_db.select(_db.jugadores)..where(
              ($JugadoresTable t) =>
                  t.id.equals(jugadorId) & t.eliminadoEn.isNull(),
            ))
            .getSingleOrNull();
    if (fila == null) throw FallaNoEncontrado('Jugador $jugadorId no existe');
    return jugadorDeFila(fila);
  }

  void _validar(String nombre, int? numero) {
    if (nombre.trim().isEmpty) {
      throw const FallaValidacion('nombre', 'El nombre del jugador está vacío');
    }
    if (nombre.trim().length > 80) {
      throw const FallaValidacion('nombre', 'El nombre pasa de 80 caracteres');
    }
    if (numero != null && (numero < 0 || numero > 999)) {
      throw const FallaValidacion(
        'numero',
        'El número debe estar entre 0 y 999',
      );
    }
  }

  @override
  Future<Jugador> crear({
    required String equipoId,
    required String nombre,
    required Posicion posicion,
    int? numero,
  }) async {
    _validar(nombre, numero);
    final int ahora = aMilisegundos(_ahora());
    final String id = _nuevoId();
    try {
      await _db
          .into(_db.jugadores)
          .insert(
            JugadoresCompanion.insert(
              id: id,
              creadoEn: ahora,
              actualizadoEn: ahora,
              equipoId: equipoId,
              nombre: nombre.trim(),
              posicion: posicion.codigo,
              numero: Value(numero),
            ),
          );
    } on Object catch (e) {
      throw FallaDatos('No se pudo guardar al jugador: $e');
    }
    return Jugador(
      id: id,
      equipoId: equipoId,
      nombre: nombre.trim(),
      posicion: posicion,
      numero: numero,
    );
  }

  @override
  Future<void> actualizar(Jugador jugador) async {
    _validar(jugador.nombre, jugador.numero);
    final int filas =
        await (_db.update(_db.jugadores)..where(
              ($JugadoresTable t) =>
                  t.id.equals(jugador.id) & t.eliminadoEn.isNull(),
            ))
            .write(
              JugadoresCompanion(
                nombre: Value(jugador.nombre.trim()),
                posicion: Value(jugador.posicion.codigo),
                numero: Value(jugador.numero),
                actualizadoEn: Value(aMilisegundos(_ahora())),
              ),
            );
    if (filas == 0) {
      throw FallaNoEncontrado('Jugador ${jugador.id} no existe');
    }
  }

  @override
  Future<void> eliminar(String jugadorId) async {
    final int ahora = aMilisegundos(_ahora());
    final int filas =
        await (_db.update(_db.jugadores)..where(
              ($JugadoresTable t) =>
                  t.id.equals(jugadorId) & t.eliminadoEn.isNull(),
            ))
            .write(
              JugadoresCompanion(
                eliminadoEn: Value(ahora),
                actualizadoEn: Value(ahora),
              ),
            );
    if (filas == 0) {
      throw FallaNoEncontrado('Jugador $jugadorId no existe');
    }
  }
}
