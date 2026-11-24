import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/errors/falla.dart';
import '../domain/validacion_jugador.dart';

/// Estado de las acciones del formulario de jugador.
sealed class GuardarJugadorEstado {
  const GuardarJugadorEstado();
}

final class GuardarJugadorInactivo extends GuardarJugadorEstado {
  const GuardarJugadorInactivo();
}

final class GuardarJugadorEnProceso extends GuardarJugadorEstado {
  const GuardarJugadorEnProceso();
}

/// La última acción falló. [alEliminar] distingue guardar de eliminar.
final class GuardarJugadorConError extends GuardarJugadorEstado {
  const GuardarJugadorConError({this.alEliminar = false});

  final bool alEliminar;
}

/// ViewModel del formulario de jugador: crear, actualizar y eliminar.
///
/// La validación de los campos la hace el `Form` de la pantalla con
/// [ValidacionJugador]; aquí se revisa otra vez por seguridad y se traducen
/// las fallas del repositorio. Cada acción devuelve `true` si salió bien, y
/// la pantalla entonces vuelve a la lista.
class GuardarJugadorViewModel extends Notifier<GuardarJugadorEstado> {
  @override
  GuardarJugadorEstado build() => const GuardarJugadorInactivo();

  Future<bool> guardar({
    String? jugadorId,
    required String nombre,
    required String numeroTexto,
    required Posicion posicion,
  }) async {
    if (state is GuardarJugadorEnProceso) return false;
    if (ValidacionJugador.nombre(nombre) != null ||
        !ValidacionJugador.numeroValido(numeroTexto)) {
      state = const GuardarJugadorConError();
      return false;
    }
    state = const GuardarJugadorEnProceso();
    try {
      final int? numero = ValidacionJugador.numero(numeroTexto);
      final repositorio = ref.read(jugadorRepositorioProvider);
      if (jugadorId == null) {
        final Equipo? equipo = ref.read(equipoActivoProvider).value;
        if (equipo == null) {
          state = const GuardarJugadorConError();
          return false;
        }
        await repositorio.crear(
          equipoId: equipo.id,
          nombre: nombre,
          posicion: posicion,
          numero: numero,
        );
      } else {
        final Jugador actual = await repositorio.obtener(jugadorId);
        await repositorio.actualizar(
          Jugador(
            id: actual.id,
            equipoId: actual.equipoId,
            nombre: nombre,
            posicion: posicion,
            numero: numero,
          ),
        );
      }
      state = const GuardarJugadorInactivo();
      return true;
    } on Falla {
      state = const GuardarJugadorConError();
      return false;
    }
  }

  Future<bool> eliminar(String jugadorId) async {
    if (state is GuardarJugadorEnProceso) return false;
    state = const GuardarJugadorEnProceso();
    try {
      await ref.read(jugadorRepositorioProvider).eliminar(jugadorId);
      state = const GuardarJugadorInactivo();
      return true;
    } on Falla {
      state = const GuardarJugadorConError(alEliminar: true);
      return false;
    }
  }
}

final guardarJugadorProvider =
    NotifierProvider.autoDispose<GuardarJugadorViewModel, GuardarJugadorEstado>(
      GuardarJugadorViewModel.new,
    );
