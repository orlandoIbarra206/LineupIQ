import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';

/// Categoría que muestra la lista de juegos (Temporada / Amistosos). Se
/// conserva mientras la app está abierta.
class CategoriaFiltro extends Notifier<CategoriaJuego> {
  @override
  CategoriaJuego build() => CategoriaJuego.temporada;

  void elegir(CategoriaJuego categoria) => state = categoria;
}

final categoriaFiltroProvider =
    NotifierProvider<CategoriaFiltro, CategoriaJuego>(CategoriaFiltro.new);

/// Todos los juegos del equipo activo (el más reciente primero).
final juegosProvider = StreamProvider.autoDispose<List<Juego>>((Ref ref) {
  final Equipo? equipo = ref.watch(equipoActivoProvider).value;
  if (equipo == null) return Stream<List<Juego>>.value(const <Juego>[]);
  return ref.watch(juegoRepositorioProvider).observarPorEquipo(equipo.id);
});

/// Un juego por id. `null` si ya no existe.
final juegoPorIdProvider = StreamProvider.autoDispose.family<Juego?, String>(
  (Ref ref, String id) => ref.watch(juegoRepositorioProvider).observar(id),
);

/// Asistencia guardada de un juego (id de jugador → presente).
final asistenciaDeJuegoProvider = FutureProvider.autoDispose
    .family<Map<String, bool>, String>(
      (Ref ref, String id) =>
          ref.watch(juegoRepositorioProvider).obtenerAsistencia(id),
    );

/// Orden al bat guardado de un juego (ids de jugador en orden). Vacío si aún
/// no se armó.
final ordenDeJuegoProvider = FutureProvider.autoDispose
    .family<List<String>, String>((Ref ref, String id) async {
      final Alineacion? alineacion = await ref
          .watch(juegoRepositorioProvider)
          .obtenerAlineacion(id);
      return alineacion?.jugadorIds ?? const <String>[];
    });

/// Orden de la lista: primero los programados (el más próximo arriba); después
/// el resto, del más reciente al más antiguo.
List<Juego> ordenarParaLista(List<Juego> juegos) {
  final List<Juego> programados =
      juegos.where((Juego j) => j.estado == EstadoJuego.programado).toList()
        ..sort((Juego a, Juego b) => a.fechaHora.compareTo(b.fechaHora));
  final List<Juego> demas =
      juegos.where((Juego j) => j.estado != EstadoJuego.programado).toList()
        ..sort((Juego a, Juego b) => b.fechaHora.compareTo(a.fechaHora));
  return <Juego>[...programados, ...demas];
}
