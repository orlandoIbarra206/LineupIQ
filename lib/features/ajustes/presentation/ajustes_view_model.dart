import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/repositorios.dart';
import '../../../core/errors/falla.dart';
import 'ajustes_providers.dart';

/// Qué acción de Ajustes falló la última vez.
enum ErrorAjustes { cerrarSesion, preferencia }

/// ViewModel de Ajustes: cerrar la sesión y cambiar preferencias. El estado es
/// el error de la última acción, o `null` si salió bien.
class AjustesViewModel extends Notifier<ErrorAjustes?> {
  @override
  ErrorAjustes? build() => null;

  /// Cierra la sesión. Al cerrarse, el router lleva a la pantalla de sesión.
  Future<void> cerrarSesion() async {
    final AutenticacionRepositorio repositorio = ref.read(
      autenticacionRepositorioProvider,
    );
    state = null;
    try {
      await repositorio.cerrarSesion();
    } on Falla {
      if (ref.mounted) state = ErrorAjustes.cerrarSesion;
    }
  }

  /// Cuántos minutos puede estar la app fuera de pantalla antes de pedir la
  /// contraseña otra vez (0 = al salir).
  Future<void> cambiarBloqueo(int minutos) async {
    final PreferenciaRepositorio repositorio = ref.read(
      preferenciaRepositorioProvider,
    );
    state = null;
    try {
      await repositorio.guardar(clavePreferenciaBloqueo, '$minutos');
    } on Object {
      if (ref.mounted) state = ErrorAjustes.preferencia;
    }
  }

  Future<void> cambiarVibracion(bool activa) async {
    final PreferenciaRepositorio repositorio = ref.read(
      preferenciaRepositorioProvider,
    );
    state = null;
    try {
      await repositorio.guardar(clavePreferenciaVibracion, '$activa');
    } on Object {
      if (ref.mounted) state = ErrorAjustes.preferencia;
    }
  }
}

final ajustesProvider =
    NotifierProvider.autoDispose<AjustesViewModel, ErrorAjustes?>(
      AjustesViewModel.new,
    );
