import 'package:lineupiq/core/domain/servicios.dart';
import 'package:lineupiq/core/errors/falla.dart';

/// El almacén de la llave protegida por el PIN del teléfono, en memoria: guarda
/// y devuelve la llave sin pedir nada, y permite simular que la persona cancela
/// el cuadro del PIN o que el teléfono ya no tiene la llave.
class AlmacenDeLlaveRapidaFalso implements AlmacenDeLlaveRapida {
  /// Lo guardado (o `null`).
  List<int>? guardada;

  /// La persona cierra el cuadro del PIN sin identificarse.
  bool cancelar = false;

  /// El teléfono no puede proteger la llave (sin bloqueo de pantalla).
  bool noDisponible = false;

  /// Cuántas veces se pidió el PIN para leer.
  int lecturas = 0;

  @override
  Future<bool> guardar(List<int> llave) async {
    if (noDisponible) throw const FallaNoDisponible('sin bloqueo de pantalla');
    if (cancelar) return false;
    guardada = List<int>.of(llave);
    return true;
  }

  @override
  Future<List<int>?> leer() async {
    lecturas++;
    if (cancelar) return null;
    final List<int>? llave = guardada;
    if (llave == null) throw const FallaDatos('la llave ya no existe');
    return List<int>.of(llave);
  }

  @override
  Future<void> borrar() async => guardada = null;
}
