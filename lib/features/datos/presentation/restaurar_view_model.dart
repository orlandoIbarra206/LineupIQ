import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/respaldo.dart';
import '../../../core/domain/servicios.dart';
import '../../../core/errors/falla.dart';

/// Estado de la hoja "Restaurar un respaldo".
final class RestaurarEstado {
  const RestaurarEstado({
    this.resumen,
    this.bytes,
    this.enProceso = false,
    this.falla,
  });

  /// De quién es el archivo elegido y cuándo se hizo; `null` mientras no se
  /// elige uno.
  final ResumenRespaldo? resumen;
  final Uint8List? bytes;

  /// Leyendo el archivo o restaurando.
  final bool enProceso;

  /// Por qué falló lo último que se intentó.
  final Falla? falla;
}

/// ViewModel de la restauración: elegir el archivo, comprobar la contraseña del
/// respaldo y, al terminar, dejar la app abierta con los datos restaurados.
///
/// No se descarta al cerrar la hoja: al restaurar, el estado de la cuenta cambia
/// y el enrutador cambia de pantalla; lo que queda por hacer (volver a leer la
/// cuenta y entrar) no depende de que la hoja siga en pantalla.
class RestaurarViewModel extends Notifier<RestaurarEstado> {
  @override
  RestaurarEstado build() => const RestaurarEstado();

  /// Vuelve al principio (al abrir la hoja otra vez).
  void reiniciar() => state = const RestaurarEstado();

  /// Abre el selector del sistema y lee el respaldo elegido.
  Future<void> elegirArchivo() async {
    if (state.enProceso) return;
    final SelectorDeArchivo selector = ref.read(selectorDeArchivoProvider);
    final ServicioRespaldo servicio = ref.read(servicioRespaldoProvider);
    state = const RestaurarEstado(enProceso: true);
    try {
      final Uint8List? bytes = await selector.elegir();
      if (bytes == null) {
        state = const RestaurarEstado(); // canceló: sigue donde estaba
        return;
      }
      final ResumenRespaldo resumen = servicio.leer(bytes);
      state = RestaurarEstado(resumen: resumen, bytes: bytes);
    } on Falla catch (falla) {
      state = RestaurarEstado(falla: falla);
    }
  }

  /// Restaura el respaldo elegido con [secreto] (la contraseña del respaldo o su
  /// código de recuperación). Devuelve con qué se abrió, o `null` si falló (el
  /// motivo queda en el estado). Todavía no cambia la app: ver [terminar].
  Future<SecretoDeRespaldo?> restaurar(String secreto) async {
    final Uint8List? bytes = state.bytes;
    if (state.enProceso || bytes == null || secreto.isEmpty) return null;
    final ServicioRespaldo servicio = ref.read(servicioRespaldoProvider);
    final ResumenRespaldo? resumen = state.resumen;
    state = RestaurarEstado(resumen: resumen, bytes: bytes, enProceso: true);
    try {
      final SecretoDeRespaldo usado = await servicio.restaurar(bytes, secreto);
      return usado;
    } on Falla catch (falla) {
      state = RestaurarEstado(resumen: resumen, bytes: bytes, falla: falla);
      return null;
    }
  }

  /// Después de restaurar: vuelve a leer la cuenta y la base de datos (ahora son
  /// las del respaldo) y, si se abrió con la contraseña, entra con ella para no
  /// pedirla otra vez. Con el código de recuperación se queda en la pantalla de
  /// bloqueo, donde el mismo código sirve para elegir una contraseña nueva.
  Future<void> terminar(String secreto, SecretoDeRespaldo usado) async {
    ref.read(reiniciarCuentaYBaseProvider)();
    state = const RestaurarEstado();
    if (usado != SecretoDeRespaldo.contrasena) return;
    try {
      await ref.read(autenticacionRepositorioProvider).iniciarSesion(secreto);
    } on Falla {
      // Se queda en la pantalla de bloqueo: ahí se puede escribir la contraseña.
    }
  }
}

final restaurarProvider = NotifierProvider<RestaurarViewModel, RestaurarEstado>(
  RestaurarViewModel.new,
);
