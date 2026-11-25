/// Qué tiene mal el nombre de usuario escrito en el formulario de sesión.
enum ErrorNombreUsuario { vacio, largo }

/// Reglas del nombre de usuario de la sesión local.
///
/// Es un nombre para mostrar ("Orlando", "Coach Ibarra"): no tiene que ser único
/// ni sin espacios, porque en modo local no hay a quién preguntarle ni con quién
/// compararlo.
abstract final class NombreUsuario {
  static const int largoMaximo = 40;

  /// `null` si [texto] sirve; si no, qué tiene mal. Los espacios de los
  /// extremos no cuentan.
  static ErrorNombreUsuario? validar(String? texto) {
    final String limpio = (texto ?? '').trim();
    if (limpio.isEmpty) return ErrorNombreUsuario.vacio;
    if (limpio.length > largoMaximo) return ErrorNombreUsuario.largo;
    return null;
  }
}
