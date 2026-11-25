import 'package:drift/drift.dart';

import '../domain/entidades.dart';
import '../domain/enums.dart';
import '../domain/repositorios.dart';
import '../errors/falla.dart';
import 'base_de_datos.dart';
import 'convertidores.dart';

class RepositorioEquipoDrift implements EquipoRepositorio {
  RepositorioEquipoDrift(this._db, this._nuevoId, this._ahora);

  final BaseDeDatos _db;
  final IdGenerador _nuevoId;
  final Reloj _ahora;

  @override
  Stream<Equipo?> observarActivo() {
    final SimpleSelectStatement<$EquiposTable, EquipoFila> consulta =
        _db.select(_db.equipos)
          ..where(($EquiposTable t) => t.eliminadoEn.isNull())
          ..orderBy([($EquiposTable t) => OrderingTerm.asc(t.creadoEn)])
          ..limit(1);
    return consulta.watchSingleOrNull().map(
      (EquipoFila? f) => f == null ? null : equipoDeFila(f),
    );
  }

  @override
  Future<Equipo> crear({
    required String nombre,
    required TipoJuego tipoJuego,
  }) async {
    final String limpio = nombre.trim();
    if (limpio.isEmpty) {
      throw const FallaValidacion('nombre', 'El nombre del equipo está vacío');
    }
    if (limpio.length > 80) {
      throw const FallaValidacion('nombre', 'El nombre pasa de 80 caracteres');
    }
    final int ahora = aMilisegundos(_ahora());
    final String id = _nuevoId();
    try {
      await _db
          .into(_db.equipos)
          .insert(
            EquiposCompanion.insert(
              id: id,
              creadoEn: ahora,
              actualizadoEn: ahora,
              nombre: limpio,
              tipoJuego: tipoJuego.codigo,
            ),
          );
    } on Object catch (e) {
      throw FallaDatos('No se pudo guardar el equipo: $e');
    }
    return Equipo(id: id, nombre: limpio, tipoJuego: tipoJuego);
  }

  @override
  Future<Equipo> actualizar({
    required String id,
    required String nombre,
    required TipoJuego tipoJuego,
  }) async {
    final String limpio = nombre.trim();
    if (limpio.isEmpty) {
      throw const FallaValidacion('nombre', 'El nombre del equipo está vacío');
    }
    if (limpio.length > 80) {
      throw const FallaValidacion('nombre', 'El nombre pasa de 80 caracteres');
    }
    final int filas;
    try {
      filas =
          await (_db.update(_db.equipos)..where(
                ($EquiposTable t) => t.id.equals(id) & t.eliminadoEn.isNull(),
              ))
              .write(
                EquiposCompanion(
                  nombre: Value(limpio),
                  tipoJuego: Value(tipoJuego.codigo),
                  actualizadoEn: Value(aMilisegundos(_ahora())),
                ),
              );
    } on Object catch (e) {
      throw FallaDatos('No se pudo guardar el equipo: $e');
    }
    if (filas == 0) throw FallaNoEncontrado('Equipo $id no existe');
    return Equipo(id: id, nombre: limpio, tipoJuego: tipoJuego);
  }
}
