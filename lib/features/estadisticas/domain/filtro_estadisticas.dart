import '../../../core/domain/enums.dart';
import 'juego_con_turnos.dart';

/// Qué juegos entran en las estadísticas.
enum AlcanceStats {
  /// Los juegos de la categoría Temporada.
  temporada,

  /// Los cinco juegos de temporada más recientes.
  ultimos5,

  /// Los juegos de la categoría Amistoso.
  amistosos,
}

/// Cuántos juegos abarca "Últimos 5".
const int juegosRecientes = 5;

/// El filtro de las estadísticas: el alcance y, opcionalmente, una modalidad.
/// Sin modalidad (`null`) se combinan Fastpitch y Slowpitch.
final class FiltroStats {
  const FiltroStats({this.alcance = AlcanceStats.temporada, this.modalidad});

  final AlcanceStats alcance;
  final TipoJuego? modalidad;

  FiltroStats conAlcance(AlcanceStats nuevo) =>
      FiltroStats(alcance: nuevo, modalidad: modalidad);

  FiltroStats conModalidad(TipoJuego? nueva) =>
      FiltroStats(alcance: alcance, modalidad: nueva);

  @override
  bool operator ==(Object other) =>
      other is FiltroStats &&
      other.alcance == alcance &&
      other.modalidad == modalidad;

  @override
  int get hashCode => Object.hash(alcance, modalidad);
}

/// Los juegos de la categoría del [alcance], sin tocar la modalidad.
List<JuegoConTurnos> _deLaCategoria(
  List<JuegoConTurnos> todos,
  AlcanceStats alcance,
) {
  final CategoriaJuego categoria = alcance == AlcanceStats.amistosos
      ? CategoriaJuego.amistoso
      : CategoriaJuego.temporada;
  return <JuegoConTurnos>[
    for (final JuegoConTurnos j in todos)
      if (j.juego.categoria == categoria) j,
  ];
}

/// Las modalidades con juegos dentro del alcance (sin importar la modalidad
/// elegida), para saber si vale la pena ofrecer ese filtro.
Set<TipoJuego> modalidadesDisponibles(
  List<JuegoConTurnos> todos,
  AlcanceStats alcance,
) => <TipoJuego>{
  for (final JuegoConTurnos j in _deLaCategoria(todos, alcance))
    j.juego.tipoJuego,
};

/// Los juegos que cubre [filtro], del más antiguo al más reciente. "Últimos 5"
/// toma los cinco más recientes **de la modalidad elegida**.
List<JuegoConTurnos> seleccionarJuegos(
  List<JuegoConTurnos> todos,
  FiltroStats filtro,
) {
  final List<JuegoConTurnos> base = <JuegoConTurnos>[
    for (final JuegoConTurnos j in _deLaCategoria(todos, filtro.alcance))
      if (filtro.modalidad == null || j.juego.tipoJuego == filtro.modalidad) j,
  ];
  if (filtro.alcance != AlcanceStats.ultimos5) return base;
  return base.length <= juegosRecientes
      ? base
      : base.sublist(base.length - juegosRecientes);
}
