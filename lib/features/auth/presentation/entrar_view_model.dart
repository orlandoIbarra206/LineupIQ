import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/data/datos_del_telefono.dart';
import '../../../core/domain/nube.dart';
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
    final PreferenciaRepositorio acceso = ref.read(preferenciaAccesoProvider);
    final CuentaNube? nube = _cuentaNube();
    state = const EntrarEnProceso();
    try {
      await repositorio.iniciarSesion(contrasena);
      if (nube != null) {
        unawaited(_reconectarNube(nube, acceso, contrasena));
      }
      if (ref.mounted) state = const EntrarInactivo();
    } on Falla catch (falla) {
      if (ref.mounted) state = EntrarConError(falla);
    }
  }

  /// `null` si Firebase no está disponible: abrir la app nunca depende de él.
  CuentaNube? _cuentaNube() {
    try {
      return ref.read(cuentaNubeProvider);
    } on Object {
      return null;
    }
  }

  /// Si la sesión de la nube se perdió (caducó o se cerró) y hay señal, se
  /// vuelve a abrir con la contraseña recién escrita. Sin señal no pasa nada:
  /// la app funciona igual y se intentará la próxima vez.
  Future<void> _reconectarNube(
    CuentaNube nube,
    PreferenciaRepositorio acceso,
    String contrasena,
  ) async {
    try {
      final String? correo = await acceso.obtener(clavePreferenciaCorreo);
      if (correo == null || nube.correoActual != null) return;
      await nube.entrar(correo: correo, contrasena: contrasena);
    } on Object {
      // Sin señal o sin Firebase: se usa solo la base del teléfono.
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
