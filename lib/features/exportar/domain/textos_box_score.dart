/// Los textos (ya en español) que llevan el PDF y la imagen del box score.
///
/// Se arman en la capa de presentación a partir de las cadenas localizadas y
/// llegan aquí como datos, así los generadores no dependen de Flutter y se
/// pueden probar solos.
final class TextosBoxScore {
  const TextosBoxScore({
    required this.titulo,
    required this.detalle,
    required this.resultado,
    required this.marcadorPorEntrada,
    required this.boxScore,
    required this.bateador,
    required this.alBat,
    required this.hits,
    required this.carreras,
    required this.impulsadas,
    required this.basesPorBolas,
    required this.ponches,
    required this.total,
    required this.totales,
    required this.sinTurnos,
    required this.pie,
    this.notas = '',
  });

  /// "Halcones de Ejemplo 4 – 2 Cuervos".
  final String titulo;

  /// "mar, 24 nov · 5:00 · Campo 2 · Temporada · Slowpitch".
  final String detalle;

  /// "Ganado", "Perdido" o "Empate" (solo en un juego finalizado).
  final String resultado;

  final String marcadorPorEntrada;
  final String boxScore;
  final String bateador;
  final String alBat;
  final String hits;
  final String carreras;
  final String impulsadas;
  final String basesPorBolas;
  final String ponches;

  /// Cabecera de la columna del total del marcador por entrada ("T").
  final String total;

  /// Etiqueta de la fila de totales del box score ("Totales").
  final String totales;

  /// Se muestra en lugar de la tabla cuando no se anotó un solo turno.
  final String sinTurnos;

  /// Pie de página ("Hecho con LineupIQ").
  final String pie;

  /// Nota bajo el box score ("Golpeados (HBP): Carla"). Vacía si no hay.
  final String notas;
}
