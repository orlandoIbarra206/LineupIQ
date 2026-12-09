/// Error tipado del dominio y de los datos. La interfaz nunca muestra una
/// excepción cruda: traduce una [Falla] a un mensaje en español.
sealed class Falla implements Exception {
  const Falla(this.detalle);

  /// Descripción técnica, para registro y pruebas. No se muestra al usuario.
  final String detalle;

  @override
  String toString() => '$runtimeType: $detalle';
}

/// Un dato no cumple una regla de entrada (nombre vacío, número negativo…).
final class FallaValidacion extends Falla {
  const FallaValidacion(this.campo, super.detalle);

  /// Campo afectado, para que la pantalla marque el campo correcto.
  final String campo;
}

/// La acción no está permitida en el estado actual (por ejemplo, registrar un
/// turno en un juego que no está en curso).
final class FallaRegla extends Falla {
  const FallaRegla(super.detalle);
}

/// El registro pedido no existe o fue eliminado.
final class FallaNoEncontrado extends Falla {
  const FallaNoEncontrado(super.detalle);
}

/// Falló el almacenamiento local.
final class FallaDatos extends Falla {
  const FallaDatos(super.detalle);
}

/// La contraseña (o el código de recuperación) no es correcta, o hay que
/// esperar antes de volver a intentar.
final class FallaAcceso extends Falla {
  const FallaAcceso(
    super.detalle, {
    this.intentosRestantes = 0,
    this.esperaHasta,
  });

  /// Intentos que quedan antes de la próxima espera.
  final int intentosRestantes;

  /// Si es futuro, hay que esperar hasta ese momento para volver a intentar.
  final DateTime? esperaHasta;
}

/// Por qué no se pudo restaurar un respaldo.
enum MotivoRespaldo {
  /// El archivo no es un respaldo de LineupIQ.
  noEsRespaldo,

  /// Es un respaldo, pero está incompleto o alterado.
  danado,

  /// Lo hizo una versión más nueva de la app.
  deVersionNueva,

  /// Este teléfono ya tiene una cuenta: restaurar la reemplazaría.
  yaHayCuenta,

  /// La contraseña (o el código de recuperación) no abre ese respaldo.
  secretoIncorrecto,
}

/// No se pudo leer o restaurar un respaldo.
final class FallaRespaldo extends Falla {
  const FallaRespaldo(this.motivo, super.detalle);

  final MotivoRespaldo motivo;
}

/// Por qué falló algo de la cuenta o los datos en la nube.
enum MotivoNube {
  sinInternet,
  correoEnUso,
  correoInvalido,

  /// El correo no existe o la contraseña no es la correcta.
  credenciales,
  contrasenaDebil,
  demasiadosIntentos,

  /// No hay sesión en la nube (hay que volver a entrar).
  sinSesion,
  otro,
}

/// Falló la cuenta o la base de datos en la nube.
final class FallaNube extends Falla {
  const FallaNube(this.motivo, super.detalle);

  final MotivoNube motivo;
}

/// Este teléfono no puede hacer lo pedido (por ejemplo, proteger la llave con
/// el PIN porque no tiene un bloqueo de pantalla o su Android es muy viejo).
final class FallaNoDisponible extends Falla {
  const FallaNoDisponible(super.detalle);
}
