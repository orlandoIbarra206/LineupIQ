import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/acceso.dart';
import '../../../core/domain/repositorios.dart';
import '../../../core/errors/falla.dart';

/// A qué parte de la pantalla de Seguridad pertenece un resultado.
enum SeccionSeguridad { cambiarContrasena, nuevoCodigo }

/// Estado de la pantalla de Seguridad. Las dos acciones piden la contraseña
/// actual y comparten el contador de intentos del repositorio.
final class SeguridadEstado {
  const SeguridadEstado({
    this.enProceso = false,
    this.seccion,
    this.falla,
    this.contrasenaCambiada = false,
  });

  final bool enProceso;

  /// La parte de la pantalla donde mostrar [falla] o el aviso de éxito.
  final SeccionSeguridad? seccion;

  /// Por qué falló la última acción (contraseña actual incorrecta, espera,
  /// almacenamiento), o `null`.
  final Falla? falla;

  /// La contraseña se cambió bien.
  final bool contrasenaCambiada;
}

/// ViewModel de Seguridad: cambiar la contraseña y generar otro código de
/// recuperación.
class SeguridadViewModel extends Notifier<SeguridadEstado> {
  @override
  SeguridadEstado build() => const SeguridadEstado();

  /// Devuelve `true` si se cambió. El código de recuperación no cambia.
  Future<bool> cambiarContrasena({
    required String actual,
    required String nueva,
  }) async {
    if (state.enProceso) return false;
    if (actual.isEmpty || ReglasContrasena.validar(nueva) != null) {
      return false; // el formulario ya marca el campo
    }
    final AutenticacionRepositorio repositorio = ref.read(
      autenticacionRepositorioProvider,
    );
    state = const SeguridadEstado(
      enProceso: true,
      seccion: SeccionSeguridad.cambiarContrasena,
    );
    try {
      await repositorio.cambiarContrasena(actual: actual, nueva: nueva);
      if (ref.mounted) {
        state = const SeguridadEstado(
          seccion: SeccionSeguridad.cambiarContrasena,
          contrasenaCambiada: true,
        );
      }
      return true;
    } on Falla catch (falla) {
      if (ref.mounted) {
        state = SeguridadEstado(
          seccion: SeccionSeguridad.cambiarContrasena,
          falla: falla,
        );
      }
      return false;
    }
  }

  /// Genera el código y lo deja para mostrar; el router lleva a su pantalla.
  Future<void> generarCodigo(String contrasena) async {
    if (state.enProceso || contrasena.isEmpty) return;
    final AutenticacionRepositorio repositorio = ref.read(
      autenticacionRepositorioProvider,
    );
    final CodigoPendiente codigoPendiente = ref.read(
      codigoPendienteProvider.notifier,
    );
    state = const SeguridadEstado(
      enProceso: true,
      seccion: SeccionSeguridad.nuevoCodigo,
    );
    try {
      codigoPendiente.mostrar(
        await repositorio.nuevoCodigoDeRecuperacion(contrasena),
      );
      if (ref.mounted) state = const SeguridadEstado();
    } on Falla catch (falla) {
      if (ref.mounted) {
        state = SeguridadEstado(
          seccion: SeccionSeguridad.nuevoCodigo,
          falla: falla,
        );
      }
    }
  }
}

final seguridadProvider =
    NotifierProvider.autoDispose<SeguridadViewModel, SeguridadEstado>(
      SeguridadViewModel.new,
    );
