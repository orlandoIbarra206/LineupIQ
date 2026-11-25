import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/acceso.dart';
import '../../../core/domain/repositorios.dart';
import '../../../core/errors/falla.dart';

/// Estado de la pantalla de recuperación.
sealed class RecuperarEstado {
  const RecuperarEstado();
}

final class RecuperarInactivo extends RecuperarEstado {
  const RecuperarInactivo();
}

final class RecuperarEnProceso extends RecuperarEstado {
  const RecuperarEnProceso();
}

/// El código no sirvió (o no se pudo guardar): [falla] dice cuántos intentos
/// quedan o cuánto hay que esperar.
final class RecuperarConError extends RecuperarEstado {
  const RecuperarConError(this.falla);

  final Falla falla;
}

/// ViewModel de "Recupera tu cuenta": con el código de recuperación se elige
/// una contraseña nueva. Se abre la sesión y aparece el código **nuevo** (el
/// usado deja de servir), que hay que guardar.
class RecuperarViewModel extends Notifier<RecuperarEstado> {
  @override
  RecuperarEstado build() => const RecuperarInactivo();

  Future<void> restablecer({
    required String codigo,
    required String nueva,
  }) async {
    if (state is RecuperarEnProceso) return;
    if (!CodigoRecuperacion.tieneForma(codigo) ||
        ReglasContrasena.validar(nueva) != null) {
      return; // el formulario ya marca el campo
    }
    final AutenticacionRepositorio repositorio = ref.read(
      autenticacionRepositorioProvider,
    );
    final CodigoPendiente codigoPendiente = ref.read(
      codigoPendienteProvider.notifier,
    );
    state = const RecuperarEnProceso();
    try {
      codigoPendiente.mostrar(
        await repositorio.restablecerContrasena(codigo: codigo, nueva: nueva),
      );
      if (ref.mounted) state = const RecuperarInactivo();
    } on Falla catch (falla) {
      if (ref.mounted) state = RecuperarConError(falla);
    }
  }
}

final recuperarProvider =
    NotifierProvider.autoDispose<RecuperarViewModel, RecuperarEstado>(
      RecuperarViewModel.new,
    );
