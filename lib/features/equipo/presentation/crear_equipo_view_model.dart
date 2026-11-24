import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/enums.dart';
import '../../../core/errors/falla.dart';

enum ErrorNombreEquipo { vacio, largo }

/// Estado de la pantalla "Crea tu equipo".
sealed class CrearEquipoEstado {
  const CrearEquipoEstado();
}

final class CrearEquipoInactivo extends CrearEquipoEstado {
  const CrearEquipoInactivo();
}

final class CrearEquipoGuardando extends CrearEquipoEstado {
  const CrearEquipoGuardando();
}

final class CrearEquipoConError extends CrearEquipoEstado {
  const CrearEquipoConError({this.nombre, this.alGuardar = false});

  /// Error de validación del nombre, si lo hay.
  final ErrorNombreEquipo? nombre;

  /// Falló el almacenamiento aunque los datos eran válidos.
  final bool alGuardar;
}

/// ViewModel de "Crea tu equipo". Al terminar bien no navega: el router
/// observa `equipoActivoProvider` y redirige solo.
class CrearEquipoViewModel extends Notifier<CrearEquipoEstado> {
  @override
  CrearEquipoEstado build() => const CrearEquipoInactivo();

  Future<void> crear({
    required String nombre,
    required TipoJuego tipoJuego,
  }) async {
    if (state is CrearEquipoGuardando) return;
    final String limpio = nombre.trim();
    if (limpio.isEmpty) {
      state = const CrearEquipoConError(nombre: ErrorNombreEquipo.vacio);
      return;
    }
    if (limpio.length > 80) {
      state = const CrearEquipoConError(nombre: ErrorNombreEquipo.largo);
      return;
    }
    state = const CrearEquipoGuardando();
    try {
      await ref
          .read(equipoRepositorioProvider)
          .crear(nombre: limpio, tipoJuego: tipoJuego);
      state = const CrearEquipoInactivo();
    } on Falla {
      state = const CrearEquipoConError(alGuardar: true);
    }
  }
}

final crearEquipoProvider =
    NotifierProvider.autoDispose<CrearEquipoViewModel, CrearEquipoEstado>(
      CrearEquipoViewModel.new,
    );
