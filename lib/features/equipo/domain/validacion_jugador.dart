/// Errores de validación del nombre de un jugador.
enum ErrorNombreJugador { vacio, largo }

/// Reglas de entrada del formulario de jugador, como funciones puras.
///
/// Son las mismas que aplica el repositorio como defensa; la pantalla las
/// usa para mostrar el error junto al campo. Los mensajes (en español) viven
/// en la capa de presentación, no aquí.
abstract final class ValidacionJugador {
  static const int maxNombre = 80;
  static const int maxNumero = 999;

  /// `null` si el nombre es válido.
  static ErrorNombreJugador? nombre(String? texto) {
    final String limpio = (texto ?? '').trim();
    if (limpio.isEmpty) return ErrorNombreJugador.vacio;
    if (limpio.length > maxNombre) return ErrorNombreJugador.largo;
    return null;
  }

  /// El número es opcional: vacío es válido y significa "sin número".
  /// Devuelve `true` si [texto] es vacío o un entero de 0 a 999.
  static bool numeroValido(String? texto) {
    final String limpio = (texto ?? '').trim();
    if (limpio.isEmpty) return true;
    final int? n = int.tryParse(limpio);
    return n != null && n >= 0 && n <= maxNumero;
  }

  /// Convierte el texto del campo en número. Vacío → `null`.
  /// Llamar solo después de comprobar [numeroValido].
  static int? numero(String? texto) {
    final String limpio = (texto ?? '').trim();
    return limpio.isEmpty ? null : int.parse(limpio);
  }
}
