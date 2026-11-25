import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';

/// Conteos de turnos al bat y promedios derivados.
///
/// Los promedios son `null` cuando no hay datos para calcularlos (por ejemplo
/// AVG con 0 turnos oficiales): se muestran como "—", nunca como `.000`, que
/// sería un dato falso. Un `.000` real (0 hits en 3 turnos) sí es `0.0`.
final class EstadisticasResumen {
  const EstadisticasResumen({
    this.turnos = 0,
    this.sencillos = 0,
    this.dobles = 0,
    this.triples = 0,
    this.jonrones = 0,
    this.basesPorBolas = 0,
    this.ponches = 0,
    this.outs = 0,
    this.errores = 0,
    this.golpeados = 0,
    this.elevadosSacrificio = 0,
    this.jugadasSeleccion = 0,
    this.carrerasImpulsadas = 0,
    this.robos = 0,
    this.atrapadoRobando = 0,
  });

  /// Apariciones al plato (todos los eventos).
  final int turnos;
  final int sencillos;
  final int dobles;
  final int triples;
  final int jonrones;
  final int basesPorBolas;
  final int ponches;
  final int outs;
  final int errores;

  /// Veces golpeado por el lanzamiento (HBP).
  final int golpeados;

  /// Elevados de sacrificio (SF).
  final int elevadosSacrificio;

  /// Jugadas de selección (FC). Cuentan como turno oficial al bat.
  final int jugadasSeleccion;
  final int carrerasImpulsadas;

  /// Bases robadas (SB). Un robo no es turno al bat: no entra en [turnos] ni en
  /// [alBat].
  final int robos;

  /// Veces que fue out al intentar robar (CS). Tampoco es turno al bat.
  final int atrapadoRobando;

  /// Turnos oficiales al bat (AB): todo menos la base por bolas, el bateador
  /// golpeado y el elevado de sacrificio. Un error y una jugada de selección
  /// sí cuentan (sin hit).
  int get alBat => turnos - basesPorBolas - golpeados - elevadosSacrificio;

  int get hits => sencillos + dobles + triples + jonrones;

  /// Bases totales (TB): 1·1B + 2·2B + 3·3B + 4·HR.
  int get basesTotales => sencillos + 2 * dobles + 3 * triples + 4 * jonrones;

  /// AVG = H / AB.
  double? get avg => alBat == 0 ? null : hits / alBat;

  /// OBP = (H + BB + HBP) / (AB + BB + HBP + SF).
  double? get obp {
    final int base = alBat + basesPorBolas + golpeados + elevadosSacrificio;
    return base == 0 ? null : (hits + basesPorBolas + golpeados) / base;
  }

  /// SLG = TB / AB.
  double? get slg => alBat == 0 ? null : basesTotales / alBat;

  /// OPS = OBP + SLG. Sin datos de alguno de los dos, no hay OPS.
  double? get ops {
    final double? a = obp;
    final double? b = slg;
    return (a == null || b == null) ? null : a + b;
  }
}

/// Calcula estadísticas a partir de eventos de turno al bat.
///
/// Recibe los eventos ya filtrados (por jugador, modalidad, temporada…): el
/// filtro es responsabilidad de quien consulta, no del cálculo.
final class CalculadoraEstadisticas {
  const CalculadoraEstadisticas();

  EstadisticasResumen calcular(Iterable<EventoTurno> eventos) {
    int turnos = 0;
    int sencillos = 0;
    int dobles = 0;
    int triples = 0;
    int jonrones = 0;
    int basesPorBolas = 0;
    int ponches = 0;
    int outs = 0;
    int errores = 0;
    int golpeados = 0;
    int sacrificios = 0;
    int selecciones = 0;
    int impulsadas = 0;
    int robos = 0;
    int atrapados = 0;

    for (final EventoTurno e in eventos) {
      // Los robos no son turno al bat: se cuentan aparte y no tocan AB ni AVG.
      if (e.resultado.esRobo) {
        e.resultado == TipoResultado.roboDeBase ? robos++ : atrapados++;
        continue;
      }
      turnos++;
      impulsadas += e.carrerasImpulsadas;
      switch (e.resultado) {
        case TipoResultado.sencillo:
          sencillos++;
        case TipoResultado.doble:
          dobles++;
        case TipoResultado.triple:
          triples++;
        case TipoResultado.homerun:
          jonrones++;
        case TipoResultado.basePorBolas:
          basesPorBolas++;
        case TipoResultado.ponche:
          ponches++;
        case TipoResultado.out:
          outs++;
        case TipoResultado.error:
          errores++;
        case TipoResultado.bateadorGolpeado:
          golpeados++;
        case TipoResultado.elevadoSacrificio:
          sacrificios++;
        case TipoResultado.jugadaSeleccion:
          selecciones++;
        case TipoResultado.roboDeBase || TipoResultado.atrapadoRobando:
          break; // ya contados arriba
      }
    }

    return EstadisticasResumen(
      turnos: turnos,
      sencillos: sencillos,
      dobles: dobles,
      triples: triples,
      jonrones: jonrones,
      basesPorBolas: basesPorBolas,
      ponches: ponches,
      outs: outs,
      errores: errores,
      golpeados: golpeados,
      elevadosSacrificio: sacrificios,
      jugadasSeleccion: selecciones,
      carrerasImpulsadas: impulsadas,
      robos: robos,
      atrapadoRobando: atrapados,
    );
  }

  /// Carreras anotadas por cada jugador (R). Sale de los movimientos
  /// guardados: cuenta cada vez que un corredor, incluido el bateador, llega a
  /// home. Los jugadores sin carreras no aparecen.
  Map<String, int> carrerasAnotadasPorJugador(Iterable<EventoTurno> eventos) {
    final Map<String, int> carreras = <String, int>{};
    for (final EventoTurno e in eventos) {
      for (final MovimientoCorredor m in e.movimientos) {
        if (m.hasta == UbicacionCorredor.home) {
          carreras[m.jugadorId] = (carreras[m.jugadorId] ?? 0) + 1;
        }
      }
    }
    return carreras;
  }

  /// Estadísticas de cada jugador que aparece en [eventos].
  Map<String, EstadisticasResumen> porJugador(Iterable<EventoTurno> eventos) {
    final Map<String, List<EventoTurno>> grupos = <String, List<EventoTurno>>{};
    for (final EventoTurno e in eventos) {
      grupos.putIfAbsent(e.jugadorId, () => <EventoTurno>[]).add(e);
    }
    return <String, EstadisticasResumen>{
      for (final MapEntry<String, List<EventoTurno>> g in grupos.entries)
        g.key: calcular(g.value),
    };
  }
}
