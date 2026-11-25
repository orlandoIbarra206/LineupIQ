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
  const EntrarConError(this.falla, {this.porDispositivo = false});

  final Falla falla;

  /// El intento fue con el PIN del teléfono y no con la contraseña.
  final bool porDispositivo;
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

  /// Entra con el PIN, patrón o huella del teléfono. Si la persona cancela no
  /// pasa nada: sigue la pantalla de la contraseña.
  Future<void> entrarConDispositivo() async {
    if (state is EntrarEnProceso) return;
    final AutenticacionRepositorio repositorio = ref.read(
      autenticacionRepositorioProvider,
    );
    state = const EntrarEnProceso();
    try {
      await repositorio.entrarConDispositivo();
      if (ref.mounted) state = const EntrarInactivo();
    } on Falla catch (falla) {
      if (ref.mounted) state = EntrarConError(falla, porDispositivo: true);
    }
  }
}

final entrarProvider =
    NotifierProvider.autoDispose<EntrarViewModel, EntrarEstado>(
      EntrarViewModel.new,
    );
