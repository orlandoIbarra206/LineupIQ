import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/errors/falla.dart';
import '../../juegos/presentation/juegos_providers.dart';
import '../domain/marcador.dart';
import '../domain/vista_captura.dart';

/// Eventos vigentes (sin los deshechos) de un juego, por secuencia.
final eventosDeJuegoProvider = StreamProvider.autoDispose
    .family<List<EventoTurno>, String>(
      (Ref ref, String id) =>
          ref.watch(eventoRepositorioProvider).observarPorJuego(id),
    );

/// Carreras del rival por entrada.
final carrerasRivalProvider = StreamProvider.autoDispose
    .family<List<CarreraRival>, String>(
      (Ref ref, String id) =>
          ref.watch(eventoRepositorioProvider).observarCarrerasRival(id),
    );

/// Marcador de un juego, o `null` mientras cargan los datos.
final marcadorProvider = Provider.autoDispose.family<Marcador?, String>((
  Ref ref,
  String id,
) {
  final List<EventoTurno>? eventos = ref
      .watch(eventosDeJuegoProvider(id))
      .value;
  final List<CarreraRival>? rival = ref.watch(carrerasRivalProvider(id)).value;
  if (eventos == null || rival == null) return null;
  return Marcador.de(eventos, rival);
});

/// Todos los jugadores del equipo activo, incluidos los que se dieron de baja
/// (sus turnos ya anotados siguen en los juegos y necesitan su nombre).
final jugadoresConBajasProvider = StreamProvider.autoDispose<List<Jugador>>((
  Ref ref,
) {
  final Equipo? equipo = ref.watch(equipoActivoProvider).value;
  if (equipo == null) return Stream<List<Jugador>>.value(const <Jugador>[]);
  return ref
      .watch(jugadorRepositorioProvider)
      .observarTodosPorEquipo(equipo.id);
});

/// La vista de captura de un juego, o el error si no se puede armar (sin
/// orden al bat, juego inexistente o datos que no encajan).
final vistaCapturaProvider = Provider.autoDispose
    .family<AsyncValue<VistaCaptura>, String>((Ref ref, String id) {
      final AsyncValue<Juego?> juego = ref.watch(juegoPorIdProvider(id));
      final AsyncValue<List<String>> orden = ref.watch(
        ordenDeJuegoProvider(id),
      );
      final AsyncValue<List<EventoTurno>> eventos = ref.watch(
        eventosDeJuegoProvider(id),
      );
      final AsyncValue<List<CarreraRival>> rival = ref.watch(
        carrerasRivalProvider(id),
      );

      for (final AsyncValue<Object?> a in <AsyncValue<Object?>>[
        juego,
        orden,
        eventos,
        rival,
      ]) {
        if (a.hasError && !a.hasValue) {
          return AsyncError<VistaCaptura>(
            a.error!,
            a.stackTrace ?? StackTrace.empty,
          );
        }
      }
      if (juego is AsyncData<Juego?> && juego.value == null) {
        return AsyncError<VistaCaptura>(
          const FallaNoEncontrado('El juego no existe'),
          StackTrace.empty,
        );
      }
      final Juego? j = juego.value;
      final List<String>? o = orden.value;
      final List<EventoTurno>? e = eventos.value;
      final List<CarreraRival>? r = rival.value;
      if (j == null || o == null || e == null || r == null) {
        return const AsyncLoading<VistaCaptura>();
      }
      try {
        return AsyncData<VistaCaptura>(
          construirVista(juego: j, orden: o, eventos: e, carrerasRival: r),
        );
      } on Falla catch (f, st) {
        return AsyncError<VistaCaptura>(f, st);
      }
    });
