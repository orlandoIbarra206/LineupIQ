import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/errors/falla.dart';
import '../../captura/domain/marcador.dart';
import '../../captura/presentation/captura_providers.dart';
import '../../estadisticas/domain/juego_con_turnos.dart';
import '../domain/box_score.dart';
import 'juegos_providers.dart';

/// El box score de un juego, calculado de sus turnos guardados. Es
/// `AsyncLoading` hasta tener todos los datos y `AsyncError` si falta alguno
/// (por ejemplo, el juego ya no existe).
final datosBoxScoreProvider = Provider.autoDispose
    .family<AsyncValue<DatosBoxScore>, String>((Ref ref, String id) {
      final AsyncValue<Juego?> juego = ref.watch(juegoPorIdProvider(id));
      final AsyncValue<List<EventoTurno>> eventos = ref.watch(
        eventosDeJuegoProvider(id),
      );
      final AsyncValue<List<CarreraRival>> rival = ref.watch(
        carrerasRivalProvider(id),
      );
      final AsyncValue<List<String>> orden = ref.watch(
        ordenDeJuegoProvider(id),
      );
      final AsyncValue<List<Jugador>> jugadores = ref.watch(
        jugadoresConBajasProvider,
      );
      final AsyncValue<Equipo?> equipo = ref.watch(equipoActivoProvider);

      for (final AsyncValue<Object?> origen in <AsyncValue<Object?>>[
        juego,
        eventos,
        rival,
        orden,
        jugadores,
        equipo,
      ]) {
        if (origen.hasError && !origen.hasValue) {
          return AsyncError<DatosBoxScore>(
            origen.error!,
            origen.stackTrace ?? StackTrace.empty,
          );
        }
      }
      if (juego is AsyncData<Juego?> && juego.value == null) {
        return AsyncError<DatosBoxScore>(
          const FallaNoEncontrado('El juego no existe'),
          StackTrace.empty,
        );
      }
      final Juego? j = juego.value;
      final List<EventoTurno>? e = eventos.value;
      final List<CarreraRival>? r = rival.value;
      final List<String>? o = orden.value;
      final List<Jugador>? js = jugadores.value;
      if (j == null || e == null || r == null || o == null || js == null) {
        return const AsyncLoading<DatosBoxScore>();
      }
      return AsyncData<DatosBoxScore>(
        construirBoxScore(
          juego: JuegoConTurnos(
            juego: j,
            eventos: e,
            marcador: Marcador.de(e, r),
          ),
          orden: o,
          jugadores: <String, Jugador>{for (final Jugador x in js) x.id: x},
          nombreEquipo: equipo.value?.nombre ?? '',
        ),
      );
    });
