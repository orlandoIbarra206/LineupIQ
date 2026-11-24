import '../domain/entidades.dart';
import '../domain/repositorios.dart';
import 'base_de_datos.dart';
import 'convertidores.dart';

class RepositorioPreferenciaDrift implements PreferenciaRepositorio {
  RepositorioPreferenciaDrift(this._db, this._ahora);

  final BaseDeDatos _db;
  final Reloj _ahora;

  @override
  Future<String?> obtener(String clave) async {
    final PreferenciaFila? fila =
        await (_db.select(_db.preferencias)
              ..where(($PreferenciasTable t) => t.clave.equals(clave)))
            .getSingleOrNull();
    return fila?.valor;
  }

  @override
  Future<void> guardar(String clave, String valor) async {
    await _db
        .into(_db.preferencias)
        .insertOnConflictUpdate(
          PreferenciasCompanion.insert(
            clave: clave,
            valor: valor,
            actualizadoEn: aMilisegundos(_ahora()),
          ),
        );
  }
}
