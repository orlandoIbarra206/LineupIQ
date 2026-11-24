import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import 'estadisticas_resumen.dart';
import 'filtro_estadisticas.dart';
import 'juego_con_turnos.dart';

/// Turnos oficiales al bat que hacen falta para aspirar a "líder de bateo" o a
/// "mejor del equipo". Con menos, un 1 de 1 (1.000) taparía a quien batea bien
/// de verdad. `[PROPUESTO]`: el valor se confirma con la liga.
const int minimoAlBatParaLider = 3;

/// Cuántas semanas se dibujan como máximo en la gráfica.
const int semanasEnGrafica = 8;

/// Juegos ganados, perdidos y empatados.
final class RecordJuegos {
  const RecordJuegos({this.ganados = 0, this.perdidos = 0, this.empatados = 0});

  final int ganados;
  final int perdidos;
  final int empatados;

  int get total => ganados + perdidos + empatados;
}

/// El AVG del equipo en una semana (lunes a domingo).
final class PuntoSemanal {
  const PuntoSemanal({
    required this.inicioSemana,
    required this.avg,
    required this.alBat,
  });

  /// El lunes de esa semana, a medianoche, en hora local.
  final DateTime inicioSemana;
  final double avg;
  final int alBat;
}

/// El AVG acumulado de un jugador después de uno de sus juegos.
final class PuntoTendencia {
  const PuntoTendencia({required this.fecha, required this.avg});

  final DateTime fecha;
  final double avg;
}

/// Lo que muestran las pantallas de estadísticas, calculado de los turnos.
/// Nada de esto se guarda: se recalcula al cambiar el filtro o los datos.
final class VistaEstadisticas {
  const VistaEstadisticas._({
    required this.filtro,
    required this.juegos,
    required this.modalidades,
    required this.equipo,
    required this.porJugador,
    required this.record,
    required this.serieSemanal,
    required this.liderId,
  });

  /// Calcula la vista de [todos] los juegos con turnos bajo [filtro].
  factory VistaEstadisticas.de(List<JuegoConTurnos> todos, FiltroStats filtro) {
    const CalculadoraEstadisticas calculadora = CalculadoraEstadisticas();
    final List<JuegoConTurnos> juegos = seleccionarJuegos(todos, filtro);
    final List<EventoTurno> eventos = <EventoTurno>[
      for (final JuegoConTurnos j in juegos) ...j.eventos,
    ];
    final Map<String, EstadisticasResumen> porJugador = calculadora.porJugador(
      eventos,
    );

    int ganados = 0;
    int perdidos = 0;
    int empatados = 0;
    for (final JuegoConTurnos j in juegos) {
      if (!j.finalizado) continue;
      if (j.marcador.nosotros > j.marcador.rival) {
        ganados++;
      } else if (j.marcador.nosotros < j.marcador.rival) {
        perdidos++;
      } else {
        empatados++;
      }
    }

    return VistaEstadisticas._(
      filtro: filtro,
      juegos: juegos,
      modalidades: modalidadesDisponibles(todos, filtro.alcance),
      equipo: calculadora.calcular(eventos),
      porJugador: porJugador,
      record: RecordJuegos(
        ganados: ganados,
        perdidos: perdidos,
        empatados: empatados,
      ),
      serieSemanal: _avgPorSemana(juegos, calculadora),
      liderId: _lider(porJugador),
    );
  }

  final FiltroStats filtro;

  /// Los juegos que cubre el filtro, del más antiguo al más reciente.
  final List<JuegoConTurnos> juegos;

  /// Modalidades con juegos en el alcance, aunque no sean la elegida.
  final Set<TipoJuego> modalidades;

  final EstadisticasResumen equipo;
  final Map<String, EstadisticasResumen> porJugador;
  final RecordJuegos record;

  /// AVG por semana, de la más antigua a la más reciente. Solo semanas con al
  /// menos un turno oficial al bat.
  final List<PuntoSemanal> serieSemanal;

  /// El mejor bateador (con al menos [minimoAlBatParaLider] turnos), o `null`.
  final String? liderId;

  bool get sinDatos => equipo.turnos == 0;

  /// Conviene ofrecer el filtro de modalidad solo si hay más de una.
  bool get variasModalidades => modalidades.length > 1;

  /// Estadísticas de un jugador en este filtro (vacías si no bateó).
  EstadisticasResumen deJugador(String jugadorId) =>
      porJugador[jugadorId] ?? const EstadisticasResumen();

  /// Cambio del AVG entre las dos últimas semanas, o `null` con menos de dos.
  double? get cambioSemanal {
    if (serieSemanal.length < 2) return null;
    return serieSemanal.last.avg - serieSemanal[serieSemanal.length - 2].avg;
  }
}

/// Las estadísticas de un jugador en cada modalidad bajo el alcance de
/// [filtro] (la modalidad del filtro se ignora: sirve para compararlas). Una
/// modalidad sin turnos del jugador queda con un resumen vacío.
Map<TipoJuego, EstadisticasResumen> resumenPorModalidad(
  List<JuegoConTurnos> todos,
  FiltroStats filtro,
  String jugadorId,
) {
  const CalculadoraEstadisticas calculadora = CalculadoraEstadisticas();
  return <TipoJuego, EstadisticasResumen>{
    for (final TipoJuego m in TipoJuego.values)
      m: calculadora.calcular(<EventoTurno>[
        for (final JuegoConTurnos j in seleccionarJuegos(
          todos,
          filtro.conModalidad(m),
        ))
          for (final EventoTurno e in j.eventos)
            if (e.jugadorId == jugadorId) e,
      ]),
  };
}

/// El lunes (a medianoche, hora local) de la semana de [fecha].
DateTime inicioDeSemana(DateTime fecha) {
  final DateTime local = fecha.toLocal();
  return DateTime(
    local.year,
    local.month,
    local.day,
  ).subtract(Duration(days: local.weekday - DateTime.monday));
}

List<PuntoSemanal> _avgPorSemana(
  List<JuegoConTurnos> juegos,
  CalculadoraEstadisticas calculadora,
) {
  final Map<DateTime, List<EventoTurno>> porSemana =
      <DateTime, List<EventoTurno>>{};
  for (final JuegoConTurnos j in juegos) {
    porSemana
        .putIfAbsent(inicioDeSemana(j.juego.fechaHora), () => <EventoTurno>[])
        .addAll(j.eventos);
  }
  final List<DateTime> semanas = porSemana.keys.toList()..sort();
  final List<PuntoSemanal> serie = <PuntoSemanal>[];
  for (final DateTime semana in semanas) {
    final EstadisticasResumen r = calculadora.calcular(porSemana[semana]!);
    final double? avg = r.avg;
    if (avg != null) {
      serie.add(PuntoSemanal(inicioSemana: semana, avg: avg, alBat: r.alBat));
    }
  }
  return serie.length <= semanasEnGrafica
      ? serie
      : serie.sublist(serie.length - semanasEnGrafica);
}

/// Mayor AVG entre quienes llegan al mínimo de turnos; el empate se decide por
/// más turnos y, si persiste, por id (así el resultado siempre es el mismo).
String? _lider(Map<String, EstadisticasResumen> porJugador) {
  final List<MapEntry<String, EstadisticasResumen>> candidatos =
      <MapEntry<String, EstadisticasResumen>>[
        for (final MapEntry<String, EstadisticasResumen> e
            in porJugador.entries)
          if (e.value.alBat >= minimoAlBatParaLider && e.value.avg != null) e,
      ];
  if (candidatos.isEmpty) return null;
  candidatos.sort((
    MapEntry<String, EstadisticasResumen> a,
    MapEntry<String, EstadisticasResumen> b,
  ) {
    final int porAvg = b.value.avg!.compareTo(a.value.avg!);
    if (porAvg != 0) return porAvg;
    final int porTurnos = b.value.alBat.compareTo(a.value.alBat);
    return porTurnos != 0 ? porTurnos : a.key.compareTo(b.key);
  });
  return candidatos.first.key;
}

/// AVG acumulado de un jugador después de cada juego en el que bateó, del más
/// antiguo al más reciente. Los juegos sin turnos oficiales no agregan punto.
List<PuntoTendencia> tendenciaDeJugador(
  List<JuegoConTurnos> juegos,
  String jugadorId,
) {
  const CalculadoraEstadisticas calculadora = CalculadoraEstadisticas();
  final List<EventoTurno> acumulados = <EventoTurno>[];
  final List<PuntoTendencia> puntos = <PuntoTendencia>[];
  for (final JuegoConTurnos j in juegos) {
    final List<EventoTurno> suyos = <EventoTurno>[
      for (final EventoTurno e in j.eventos)
        if (e.jugadorId == jugadorId) e,
    ];
    if (suyos.isEmpty) continue;
    acumulados.addAll(suyos);
    final double? avg = calculadora.calcular(acumulados).avg;
    if (avg != null) {
      puntos.add(PuntoTendencia(fecha: j.juego.fechaHora.toLocal(), avg: avg));
    }
  }
  return puntos;
}

/// El jugador con más hits en un juego, o `null` si nadie conectó hit. El
/// empate se decide por id para que el resultado sea estable.
({String jugadorId, int hits, int alBat})? destacadoDelJuego(
  JuegoConTurnos juego,
) {
  const CalculadoraEstadisticas calculadora = CalculadoraEstadisticas();
  final Map<String, EstadisticasResumen> porJugador = calculadora.porJugador(
    juego.eventos,
  );
  String? mejor;
  for (final MapEntry<String, EstadisticasResumen> e in porJugador.entries) {
    if (e.value.hits == 0) continue;
    if (mejor == null) {
      mejor = e.key;
      continue;
    }
    final EstadisticasResumen actual = porJugador[mejor]!;
    final bool gana =
        e.value.hits > actual.hits ||
        (e.value.hits == actual.hits && e.key.compareTo(mejor) < 0);
    if (gana) mejor = e.key;
  }
  if (mejor == null) return null;
  final EstadisticasResumen r = porJugador[mejor]!;
  return (jugadorId: mejor, hits: r.hits, alBat: r.alBat);
}
