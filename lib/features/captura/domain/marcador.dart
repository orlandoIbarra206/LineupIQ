import '../../../core/domain/entidades.dart';

/// Marcador de un juego, derivado de los eventos y de las carreras del rival.
/// Nunca se guarda: así no puede quedar desincronizado tras un deshacer.
final class Marcador {
  const Marcador({
    required this.nosotros,
    required this.rival,
    required this.nosotrosPorEntrada,
    required this.rivalPorEntrada,
  });

  /// Calcula el marcador con los eventos vigentes y las carreras del rival.
  factory Marcador.de(
    Iterable<EventoTurno> eventos,
    Iterable<CarreraRival> carrerasRival,
  ) {
    final Map<int, int> propias = <int, int>{};
    for (final EventoTurno e in eventos) {
      if (e.carrerasAnotadas > 0) {
        propias[e.entrada] = (propias[e.entrada] ?? 0) + e.carrerasAnotadas;
      }
    }
    final Map<int, int> rivales = <int, int>{
      for (final CarreraRival c in carrerasRival)
        if (c.carreras > 0) c.entrada: c.carreras,
    };
    return Marcador(
      nosotros: propias.values.fold(0, (int a, int b) => a + b),
      rival: rivales.values.fold(0, (int a, int b) => a + b),
      nosotrosPorEntrada: Map<int, int>.unmodifiable(propias),
      rivalPorEntrada: Map<int, int>.unmodifiable(rivales),
    );
  }

  final int nosotros;
  final int rival;

  /// Carreras por entrada (solo entradas con carreras).
  final Map<int, int> nosotrosPorEntrada;
  final Map<int, int> rivalPorEntrada;
}
