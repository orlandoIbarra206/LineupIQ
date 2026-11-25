/// Errores de validación del nombre de un equipo.
enum ErrorNombreEquipo { vacio, largo }

/// Reglas de entrada del nombre del equipo, como funciones puras. Las usan la
/// pantalla de primer uso y la de Ajustes; el repositorio aplica las mismas
/// como defensa.
abstract final class ValidacionEquipo {
  static const int maxNombre = 80;

  /// `null` si el nombre es válido.
  static ErrorNombreEquipo? nombre(String? texto) {
    final String limpio = (texto ?? '').trim();
    if (limpio.isEmpty) return ErrorNombreEquipo.vacio;
    if (limpio.length > maxNombre) return ErrorNombreEquipo.largo;
    return null;
  }
}
