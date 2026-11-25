import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/acceso.dart';
import '../../../core/domain/enums.dart';
import '../../../core/domain/nombre_usuario.dart';
import '../../../core/domain/repositorios.dart';
import '../../../core/errors/falla.dart';
import '../../equipo/domain/validacion_equipo.dart';

/// Estado de la pantalla de primer uso.
sealed class CrearCuentaEstado {
  const CrearCuentaEstado();
}

final class CrearCuentaInactivo extends CrearCuentaEstado {
  const CrearCuentaInactivo();
}

final class CrearCuentaEnProceso extends CrearCuentaEstado {
  const CrearCuentaEnProceso();
}

/// Algo falló. Los datos mal escritos los marca el formulario junto a cada
/// campo; aquí solo llega que no se pudo guardar.
final class CrearCuentaConError extends CrearCuentaEstado {
  const CrearCuentaConError();
}

/// ViewModel del primer uso: crea la cuenta y/o el equipo, según lo que falte.
///
/// - Sin cuenta ni equipo (instalación nueva): las dos cosas.
/// - Con equipo y sin cuenta (versión anterior, sin contraseña): solo la cuenta.
/// - Con cuenta y sin equipo (el equipo falló la vez anterior): solo el equipo.
///
/// Al terminar bien no navega: el router observa la cuenta y el equipo y
/// redirige solo (primero al código de recuperación, que hay que guardar).
class CrearCuentaViewModel extends Notifier<CrearCuentaEstado> {
  /// El primer uso no pregunta la modalidad (solo pide usuario, contraseña y
  /// nombre del equipo): empieza en Slowpitch y se cambia en Ajustes. Cada juego
  /// nuevo elige la suya.
  static const TipoJuego modalidadInicial = TipoJuego.slowpitch;

  @override
  CrearCuentaEstado build() => const CrearCuentaInactivo();

  Future<void> crear({
    String usuario = '',
    String contrasena = '',
    String equipo = '',
  }) async {
    if (state is CrearCuentaEnProceso) return;
    final EstadoAcceso? acceso = ref.read(accesoProvider).value;
    if (acceso == null) return;
    final bool faltaCuenta = acceso is SinCuenta;
    final bool faltaEquipo = ref.read(equipoActivoProvider).value == null;

    final bool datosValidos =
        (!faltaCuenta ||
            (NombreUsuario.validar(usuario) == null &&
                ReglasContrasena.validar(contrasena) == null)) &&
        (!faltaEquipo || ValidacionEquipo.nombre(equipo) == null);
    if (!datosValidos) {
      state = const CrearCuentaConError();
      return;
    }

    final AutenticacionRepositorio auth = ref.read(
      autenticacionRepositorioProvider,
    );
    final EquipoRepositorio equipos = ref.read(equipoRepositorioProvider);
    final CodigoPendiente codigoPendiente = ref.read(
      codigoPendienteProvider.notifier,
    );
    state = const CrearCuentaEnProceso();
    try {
      if (faltaCuenta) {
        // El código se muestra aunque el equipo falle después: es la única vez
        // que existe en claro.
        codigoPendiente.mostrar(
          await auth.crearCuenta(usuario: usuario, contrasena: contrasena),
        );
      }
      if (faltaEquipo) {
        await equipos.crear(nombre: equipo, tipoJuego: modalidadInicial);
      }
      if (ref.mounted) state = const CrearCuentaInactivo();
    } on Falla {
      if (ref.mounted) state = const CrearCuentaConError();
    }
  }
}

final crearCuentaProvider =
    NotifierProvider.autoDispose<CrearCuentaViewModel, CrearCuentaEstado>(
      CrearCuentaViewModel.new,
    );
