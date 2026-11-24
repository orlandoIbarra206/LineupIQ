/// Errores de validación del rival de un juego.
enum ErrorRival { vacio, largo }

/// Reglas de entrada del formulario de juego, como funciones puras. El
/// repositorio las repite como defensa; los mensajes viven en la presentación.
abstract final class ValidacionJuego {
  static const int maxRival = 80;
  static const int minEntradas = 1;
  static const int maxEntradas = 20;
  static const int minBateadores = 1;
  static const int maxBateadores = 30;

  /// `null` si el rival es válido.
  static ErrorRival? rival(String? texto) {
    final String limpio = (texto ?? '').trim();
    if (limpio.isEmpty) return ErrorRival.vacio;
    if (limpio.length > maxRival) return ErrorRival.largo;
    return null;
  }

  /// Número de entradas: entero de 1 a 20 (obligatorio).
  static bool entradasValidas(String? texto) =>
      _enRango(texto, minEntradas, maxEntradas);

  /// Bateadores en el orden: entero de 1 a 30 (obligatorio).
  static bool bateadoresValidos(String? texto) =>
      _enRango(texto, minBateadores, maxBateadores);

  static bool _enRango(String? texto, int min, int max) {
    final int? n = int.tryParse((texto ?? '').trim());
    return n != null && n >= min && n <= max;
  }

  /// Convierte el texto de un campo ya validado en entero.
  static int entero(String texto) => int.parse(texto.trim());
}
