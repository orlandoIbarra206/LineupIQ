import '../../../core/domain/enums.dart';

/// Corredores en las tres bases (id del jugador, o `null` si está vacía).
final class Bases {
  const Bases({this.primera, this.segunda, this.tercera});

  static const Bases vacias = Bases();

  final String? primera;
  final String? segunda;
  final String? tercera;

  /// Corredores de la base más adelantada a la más atrasada
  /// (tercera, segunda, primera).
  List<(UbicacionCorredor base, String jugadorId)> get ocupadas =>
      <(UbicacionCorredor, String)>[
        if (tercera != null) (UbicacionCorredor.tercera, tercera!),
        if (segunda != null) (UbicacionCorredor.segunda, segunda!),
        if (primera != null) (UbicacionCorredor.primera, primera!),
      ];

  int get cantidad => ocupadas.length;
  bool get estaVacia => cantidad == 0;

  /// Bases ocupadas a partir de un mapa base → jugador. Solo se leen las tres
  /// bases; cualquier otra clave se ignora.
  static Bases desde(Map<UbicacionCorredor, String> corredores) => Bases(
    primera: corredores[UbicacionCorredor.primera],
    segunda: corredores[UbicacionCorredor.segunda],
    tercera: corredores[UbicacionCorredor.tercera],
  );

  @override
  bool operator ==(Object other) =>
      other is Bases &&
      other.primera == primera &&
      other.segunda == segunda &&
      other.tercera == tercera;

  @override
  int get hashCode => Object.hash(primera, segunda, tercera);

  @override
  String toString() => 'Bases(1B: $primera, 2B: $segunda, 3B: $tercera)';
}

/// Situación del juego en un momento dado, **derivada** de los eventos.
///
/// Solo modela nuestra mitad de entrada (la del rival no se anota; de ella
/// solo se guardan las carreras). Por eso la entrada avanza cuando termina
/// nuestra mitad, y la mitad no forma parte de la situación: es siempre
/// `Juego.nuestraMitad`.
final class SituacionJuego {
  const SituacionJuego({
    this.entrada = 1,
    this.outs = 0,
    this.bases = Bases.vacias,
    this.turnosAlBat = 0,
    this.carrerasNosotros = 0,
  });

  /// Entrada en la que bateamos (1, 2, 3…). Sin tope: puede haber extra innings.
  final int entrada;

  /// Outs de nuestra mitad (0 a 2; al llegar a 3 la mitad termina).
  final int outs;
  final Bases bases;

  /// Turnos al bat completados en todo el juego. Determina quién batea:
  /// `orden[turnosAlBat % orden.length]`.
  final int turnosAlBat;
  final int carrerasNosotros;

  /// Quién batea ahora, dado el orden al bat.
  String proximoBateador(List<String> orden) {
    if (orden.isEmpty) {
      throw ArgumentError('El orden al bat está vacío');
    }
    return orden[turnosAlBat % orden.length];
  }

  @override
  bool operator ==(Object other) =>
      other is SituacionJuego &&
      other.entrada == entrada &&
      other.outs == outs &&
      other.bases == bases &&
      other.turnosAlBat == turnosAlBat &&
      other.carrerasNosotros == carrerasNosotros;

  @override
  int get hashCode =>
      Object.hash(entrada, outs, bases, turnosAlBat, carrerasNosotros);

  @override
  String toString() =>
      'SituacionJuego(entrada: $entrada, outs: $outs, $bases, '
      'turnos: $turnosAlBat, carreras: $carrerasNosotros)';
}
