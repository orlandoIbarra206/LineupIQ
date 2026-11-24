import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../juegos/presentation/juegos_providers.dart';
import '../domain/filtro_estadisticas.dart';
import '../domain/juego_con_turnos.dart';
import '../domain/vista_estadisticas.dart';

/// El filtro de estadísticas que comparten Stats, Equipo, el perfil de jugador
/// e Inicio, para que un mismo número no cambie de una pantalla a otra. Se
/// conserva mientras la app está abierta.
class FiltroStatsNotifier extends Notifier<FiltroStats> {
  @override
  FiltroStats build() => const FiltroStats();

  void elegirAlcance(AlcanceStats alcance) => state = state.conAlcance(alcance);

  /// `null` combina Fastpitch y Slowpitch.
  void elegirModalidad(TipoJuego? modalidad) =>
      state = state.conModalidad(modalidad);
}

final filtroStatsProvider = NotifierProvider<FiltroStatsNotifier, FiltroStats>(
  FiltroStatsNotifier.new,
);

/// Turnos vigentes de los juegos del equipo activo que ya empezaron.
final eventosDelEquipoProvider = StreamProvider.autoDispose<List<EventoTurno>>((
  Ref ref,
) {
  final Equipo? equipo = ref.watch(equipoActivoProvider).value;
  if (equipo == null) return Stream<List<EventoTurno>>.value(const []);
  return ref.watch(eventoRepositorioProvider).observarPorEquipo(equipo.id);
});

/// Carreras del rival de esos mismos juegos.
final carrerasRivalDelEquipoProvider =
    StreamProvider.autoDispose<List<CarreraRival>>((Ref ref) {
      final Equipo? equipo = ref.watch(equipoActivoProvider).value;
      if (equipo == null) return Stream<List<CarreraRival>>.value(const []);
      return ref
          .watch(eventoRepositorioProvider)
          .observarCarrerasRivalPorEquipo(equipo.id);
    });

/// Todos los juegos con turnos, sin filtrar. Es `AsyncLoading` hasta tener los
/// tres orígenes y `AsyncError` si alguno falla.
final juegosConTurnosProvider =
    Provider.autoDispose<AsyncValue<List<JuegoConTurnos>>>((Ref ref) {
      final AsyncValue<List<Juego>> juegos = ref.watch(juegosProvider);
      final AsyncValue<List<EventoTurno>> eventos = ref.watch(
        eventosDelEquipoProvider,
      );
      final AsyncValue<List<CarreraRival>> rival = ref.watch(
        carrerasRivalDelEquipoProvider,
      );

      for (final AsyncValue<Object?> origen in <AsyncValue<Object?>>[
        juegos,
        eventos,
        rival,
      ]) {
        if (origen.hasError && !origen.hasValue) {
          return AsyncError<List<JuegoConTurnos>>(
            origen.error!,
            origen.stackTrace ?? StackTrace.empty,
          );
        }
      }
      final List<Juego>? j = juegos.value;
      final List<EventoTurno>? e = eventos.value;
      final List<CarreraRival>? r = rival.value;
      if (j == null || e == null || r == null) {
        return const AsyncLoading<List<JuegoConTurnos>>();
      }
      return AsyncData<List<JuegoConTurnos>>(
        juegosConTurnos(juegos: j, eventos: e, carrerasRival: r),
      );
    });

/// Las estadísticas bajo el filtro elegido.
final vistaEstadisticasProvider =
    Provider.autoDispose<AsyncValue<VistaEstadisticas>>((Ref ref) {
      final FiltroStats filtro = ref.watch(filtroStatsProvider);
      return ref
          .watch(juegosConTurnosProvider)
          .whenData(
            (List<JuegoConTurnos> todos) => VistaEstadisticas.de(todos, filtro),
          );
    });
