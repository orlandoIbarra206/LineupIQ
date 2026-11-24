import 'package:drift/drift.dart';

import '../domain/entidades.dart';
import '../domain/repositorios.dart';
import '../errors/falla.dart';
import 'base_de_datos.dart';
import 'convertidores.dart';

class RepositorioTemporadaDrift implements TemporadaRepositorio {
  RepositorioTemporadaDrift(this._db, this._nuevoId, this._ahora);

  final BaseDeDatos _db;
  final IdGenerador _nuevoId;
  final Reloj _ahora;

  Temporada _entidad(TemporadaFila f) => Temporada(
    id: f.id,
    equipoId: f.equipoId,
    nombre: f.nombre,
    activa: f.activa,
  );

  @override
  Future<Temporada> obtenerOCrearActiva(
    String equipoId, {
    required String nombrePorDefecto,
  }) {
    return _db.transaction(() async {
      final TemporadaFila? activa =
          await (_db.select(_db.temporadas)
                ..where(
                  ($TemporadasTable t) =>
                      t.equipoId.equals(equipoId) &
                      t.activa.equals(true) &
                      t.eliminadoEn.isNull(),
                )
                ..orderBy([
                  ($TemporadasTable t) => OrderingTerm.desc(t.creadoEn),
                ])
                ..limit(1))
              .getSingleOrNull();
      if (activa != null) return _entidad(activa);

      final String nombre = nombrePorDefecto.trim();
      if (nombre.isEmpty) {
        throw const FallaValidacion(
          'temporada',
          'El nombre de la temporada está vacío',
        );
      }
      final int ahora = aMilisegundos(_ahora());
      final String id = _nuevoId();
      try {
        await _db
            .into(_db.temporadas)
            .insert(
              TemporadasCompanion.insert(
                id: id,
                creadoEn: ahora,
                actualizadoEn: ahora,
                equipoId: equipoId,
                nombre: nombre,
                activa: const Value(true),
              ),
            );
      } on Object catch (e) {
        throw FallaDatos('No se pudo crear la temporada: $e');
      }
      return Temporada(
        id: id,
        equipoId: equipoId,
        nombre: nombre,
        activa: true,
      );
    });
  }
}
