import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/entidades.dart';

/// Jugadores activos del equipo activo, ordenados por nombre. Vacío mientras
/// no haya equipo.
final jugadoresProvider = StreamProvider.autoDispose<List<Jugador>>((Ref ref) {
  final Equipo? equipo = ref.watch(equipoActivoProvider).value;
  if (equipo == null) return Stream<List<Jugador>>.value(const <Jugador>[]);
  return ref.watch(jugadorRepositorioProvider).observarPorEquipo(equipo.id);
});

/// Un jugador por id (para editarlo). Falla con `FallaNoEncontrado` si ya no
/// existe.
final jugadorPorIdProvider = FutureProvider.autoDispose.family<Jugador, String>(
  (Ref ref, String id) => ref.watch(jugadorRepositorioProvider).obtener(id),
);
