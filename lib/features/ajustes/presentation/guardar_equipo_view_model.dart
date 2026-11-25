import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/enums.dart';
import '../../../core/domain/repositorios.dart';
import '../../../core/errors/falla.dart';
import '../../equipo/domain/validacion_equipo.dart';

/// Estado del formulario "Editar equipo".
sealed class GuardarEquipoEstado {
  const GuardarEquipoEstado();
}

final class GuardarEquipoInactivo extends GuardarEquipoEstado {
  const GuardarEquipoInactivo();
}

final class GuardarEquipoEnProceso extends GuardarEquipoEstado {
  const GuardarEquipoEnProceso();
}

final class GuardarEquipoConError extends GuardarEquipoEstado {
  const GuardarEquipoConError();
}

/// ViewModel de "Editar equipo". Devuelve `true` si guardó, y la pantalla
/// entonces vuelve a Ajustes.
class GuardarEquipoViewModel extends Notifier<GuardarEquipoEstado> {
  @override
  GuardarEquipoEstado build() => const GuardarEquipoInactivo();

  Future<bool> guardar({
    required String equipoId,
    required String nombre,
    required TipoJuego tipoJuego,
  }) async {
    if (state is GuardarEquipoEnProceso) return false;
    if (ValidacionEquipo.nombre(nombre) != null) {
      state = const GuardarEquipoConError();
      return false;
    }
    final EquipoRepositorio repositorio = ref.read(equipoRepositorioProvider);
    state = const GuardarEquipoEnProceso();
    try {
      await repositorio.actualizar(
        id: equipoId,
        nombre: nombre,
        tipoJuego: tipoJuego,
      );
      if (ref.mounted) state = const GuardarEquipoInactivo();
      return true;
    } on Falla {
      if (ref.mounted) state = const GuardarEquipoConError();
      return false;
    }
  }
}

final guardarEquipoProvider =
    NotifierProvider.autoDispose<GuardarEquipoViewModel, GuardarEquipoEstado>(
      GuardarEquipoViewModel.new,
    );
