import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/domain/repositorios.dart';
import '../../../core/errors/falla.dart';
import '../domain/validacion_juego.dart';
import 'juegos_providers.dart';

/// Estado de las acciones sobre un juego (guardar, cancelar).
sealed class GuardarJuegoEstado {
  const GuardarJuegoEstado();
}

final class GuardarJuegoInactivo extends GuardarJuegoEstado {
  const GuardarJuegoInactivo();
}

final class GuardarJuegoEnProceso extends GuardarJuegoEstado {
  const GuardarJuegoEnProceso();
}

/// La última acción falló. [alCancelar] distingue cancelar de guardar.
final class GuardarJuegoConError extends GuardarJuegoEstado {
  const GuardarJuegoConError({this.alCancelar = false});

  final bool alCancelar;
}

/// Datos del formulario de juego, ya leídos de la pantalla.
final class DatosJuego {
  const DatosJuego({
    required this.rival,
    required this.fechaHora,
    required this.categoria,
    required this.tipoJuego,
    required this.somosLocales,
    required this.lugar,
    required this.entradas,
    required this.bateadores,
    required this.todosLosJugadores,
    required this.presentes,
    required this.orden,
  });

  final String rival;

  /// Fecha y hora locales del juego.
  final DateTime fechaHora;
  final CategoriaJuego categoria;
  final TipoJuego tipoJuego;
  final bool somosLocales;
  final String lugar;
  final int entradas;
  final int bateadores;

  /// Ids de todos los jugadores activos del equipo.
  final List<String> todosLosJugadores;

  /// Ids de quienes asisten.
  final Set<String> presentes;

  /// Ids en orden de bateo.
  final List<String> orden;
}

/// ViewModel de las acciones sobre un juego.
///
/// Guardar es todo o nada (el repositorio lo hace en una transacción): nunca
/// queda un juego sin su asistencia ni su orden. Cada acción devuelve `true`
/// si salió bien y la pantalla entonces vuelve a la anterior.
class GuardarJuegoViewModel extends Notifier<GuardarJuegoEstado> {
  @override
  GuardarJuegoEstado build() => const GuardarJuegoInactivo();

  /// Crea un juego, o edita [juegoId] si se indica. [nombreTemporada] se usa
  /// solo si hay que crear la temporada activa.
  Future<bool> guardar({
    String? juegoId,
    required DatosJuego datos,
    required String nombreTemporada,
  }) async {
    if (state is GuardarJuegoEnProceso) return false;
    if (ValidacionJuego.rival(datos.rival) != null ||
        datos.entradas < ValidacionJuego.minEntradas ||
        datos.entradas > ValidacionJuego.maxEntradas ||
        datos.bateadores < ValidacionJuego.minBateadores ||
        datos.bateadores > ValidacionJuego.maxBateadores) {
      state = const GuardarJuegoConError();
      return false;
    }
    final Equipo? equipo = ref.read(equipoActivoProvider).value;
    if (equipo == null) {
      state = const GuardarJuegoConError();
      return false;
    }

    state = const GuardarJuegoEnProceso();
    try {
      final JuegoRepositorio juegos = ref.read(juegoRepositorioProvider);
      final String? temporadaId = datos.categoria == CategoriaJuego.temporada
          ? (await ref
                    .read(temporadaRepositorioProvider)
                    .obtenerOCrearActiva(
                      equipo.id,
                      nombrePorDefecto: nombreTemporada,
                    ))
                .id
          : null;
      final String? lugar = datos.lugar.trim().isEmpty
          ? null
          : datos.lugar.trim();
      final Map<String, bool> asistencia = <String, bool>{
        for (final String id in datos.todosLosJugadores)
          id: datos.presentes.contains(id),
      };
      // El orden solo puede incluir a quienes asisten.
      final List<String> orden = datos.orden
          .where(datos.presentes.contains)
          .toList();

      if (juegoId == null) {
        await juegos.programar(
          NuevoJuego(
            equipoId: equipo.id,
            temporadaId: temporadaId,
            categoria: datos.categoria,
            tipoJuego: datos.tipoJuego,
            rival: datos.rival,
            fechaHora: datos.fechaHora,
            lugar: lugar,
            somosLocales: datos.somosLocales,
            entradasProgramadas: datos.entradas,
            bateadoresEnOrden: datos.bateadores,
          ),
          asistencia: asistencia,
          orden: orden,
        );
      } else {
        final Juego actual = await juegos.obtener(juegoId);
        await juegos.reprogramar(
          Juego(
            id: actual.id,
            equipoId: actual.equipoId,
            temporadaId: temporadaId,
            categoria: datos.categoria,
            tipoJuego: datos.tipoJuego,
            rival: datos.rival,
            fechaHora: datos.fechaHora,
            lugar: lugar,
            estado: actual.estado,
            somosLocales: datos.somosLocales,
            entradasProgramadas: datos.entradas,
            bateadoresEnOrden: datos.bateadores,
            iniciadoEn: actual.iniciadoEn,
            finalizadoEn: actual.finalizadoEn,
          ),
          asistencia: asistencia,
          orden: orden,
        );
        ref.invalidate(asistenciaDeJuegoProvider(juegoId));
        ref.invalidate(ordenDeJuegoProvider(juegoId));
      }
      state = const GuardarJuegoInactivo();
      return true;
    } on Falla {
      state = const GuardarJuegoConError();
      return false;
    }
  }

  /// Cancela un juego programado. No se puede reactivar.
  Future<bool> cancelar(String juegoId) async {
    if (state is GuardarJuegoEnProceso) return false;
    state = const GuardarJuegoEnProceso();
    try {
      await ref
          .read(juegoRepositorioProvider)
          .cambiarEstado(juegoId, EstadoJuego.cancelado);
      state = const GuardarJuegoInactivo();
      return true;
    } on Falla {
      state = const GuardarJuegoConError(alCancelar: true);
      return false;
    }
  }
}

final guardarJuegoProvider =
    NotifierProvider.autoDispose<GuardarJuegoViewModel, GuardarJuegoEstado>(
      GuardarJuegoViewModel.new,
    );
