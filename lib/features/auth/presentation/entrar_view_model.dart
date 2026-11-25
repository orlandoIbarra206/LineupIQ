import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/repositorios.dart';
import '../../../core/errors/falla.dart';

/// Estado de la pantalla de bloqueo.
sealed class EntrarEstado {
  const EntrarEstado();
}

final class EntrarInactivo extends EntrarEstado {
  const EntrarInactivo();
}

final class EntrarEnProceso extends EntrarEstado {
  const EntrarEnProceso();
}

/// La última contraseña no sirvió: [falla] dice cuántos intentos quedan o
/// cuánto hay que esperar, o es una falla de almacenamiento.
final class EntrarConError extends EntrarEstado {
  const EntrarConError(this.falla);

  final Falla falla;
}

/// ViewModel del bloqueo. Al abrirse la sesión no navega: el router observa el
/// acceso y devuelve a la persona a donde estaba.
class EntrarViewModel extends Notifier<EntrarEstado> {
  @override
  EntrarEstado build() => const EntrarInactivo();

  Future<void> entrar(String contrasena) async {
    if (state is EntrarEnProceso || contrasena.isEmpty) return;
    final AutenticacionRepositorio repositorio = ref.read(
      autenticacionRepositorioProvider,
    );
    state = const EntrarEnProceso();
    try {
      await repositorio.iniciarSesion(contrasena);
      if (ref.mounted) state = const EntrarInactivo();
    } on Falla catch (falla) {
      if (ref.mounted) state = EntrarConError(falla);
    }
  }
}

final entrarProvider =
    NotifierProvider.autoDispose<EntrarViewModel, EntrarEstado>(
      EntrarViewModel.new,
    );
