import 'dart:math' as math;

import '../../../core/domain/entidades.dart';
import '../../captura/domain/marcador.dart';
import '../../estadisticas/domain/estadisticas_resumen.dart';
import '../../estadisticas/domain/juego_con_turnos.dart';

/// Línea de un bateador en el box score. Todo sale de sus turnos del juego.
final class LineaBateador {
  const LineaBateador({
    required this.nombre,
    required this.alBat,
    required this.hits,
    required this.carreras,
    required this.impulsadas,
    required this.basesPorBolas,
    required this.ponches,
  });

  /// Nombre del bateador. En la fila de totales va vacío: el texto
  /// ("Totales") lo pone quien muestra la tabla.
  final String nombre;

  /// Turnos oficiales al bat (AB).
  final int alBat;
  final int hits;

  /// Carreras anotadas (R).
  final int carreras;

  /// Carreras impulsadas (RBI).
  final int impulsadas;
  final int basesPorBolas;
  final int ponches;
}

/// Cuántas veces le pasó algo a un bateador en el juego (por ejemplo, cuántas
/// veces fue golpeado).
typedef VecesDeJugador = ({String nombre, int veces});

/// Carreras de un equipo por entrada.
final class LineaEntradas {
  const LineaEntradas({
    required this.nombre,
    required this.porEntrada,
    required this.total,
    required this.nuestro,
  });

  final String nombre;

  /// Carreras por entrada (solo las entradas con carreras).
  final Map<int, int> porEntrada;
  final int total;

  /// `true` en la línea de nuestro equipo.
  final bool nuestro;
}

/// Todo lo que muestran el detalle de un juego terminado y las exportaciones
/// (imagen y PDF): marcador, carreras por entrada y box score de cada bateador.
/// Se calcula de los turnos guardados; nada de esto se almacena.
final class DatosBoxScore {
  const DatosBoxScore({
    required this.juego,
    required this.nombreEquipo,
    required this.marcador,
    required this.entradas,
    required this.ultimaEntrada,
    required this.lineas,
    required this.bateadores,
    required this.totales,
    required this.sinTurnos,
    this.golpeados = const <VecesDeJugador>[],
    this.elevadosSacrificio = const <VecesDeJugador>[],
    this.robos = const <VecesDeJugador>[],
    this.atrapadosRobando = const <VecesDeJugador>[],
  });

  final Juego juego;
  final String nombreEquipo;
  final Marcador marcador;

  /// Cuántas entradas se muestran: las programadas o, si se jugaron más, las
  /// que hubo.
  final int entradas;

  /// Última entrada con algo anotado. Las siguientes se muestran sin jugar.
  final int ultimaEntrada;

  /// Las dos líneas por entrada, el visitante primero.
  final List<LineaEntradas> lineas;

  /// Bateadores en el orden al bat, y después quien tenga turnos y no esté en
  /// él.
  final List<LineaBateador> bateadores;

  /// Suma de todos los bateadores (`nombre` vacío).
  final LineaBateador totales;

  /// No se anotó un solo turno: no hay box score que mostrar.
  final bool sinTurnos;

  /// Quiénes fueron golpeados por el lanzamiento (HBP) y cuántas veces. Ni el
  /// golpeado ni el elevado de sacrificio son turno oficial al bat, así que sin
  /// estas notas esos turnos no se verían en la tabla.
  final List<VecesDeJugador> golpeados;

  /// Quiénes conectaron un elevado de sacrificio (SF) y cuántas veces.
  final List<VecesDeJugador> elevadosSacrificio;

  /// Quiénes robaron base (SB) y cuántas veces. Un robo no es turno al bat: sin
  /// esta nota no se vería en la tabla.
  final List<VecesDeJugador> robos;

  /// Quiénes fueron out al intentar robar (CS) y cuántas veces.
  final List<VecesDeJugador> atrapadosRobando;

  int get nosotros => marcador.nosotros;
  int get rival => marcador.rival;
}

/// Arma el box score de [juego].
///
/// [orden] es el orden al bat guardado, [jugadores] sirve para los nombres
/// (incluye a quienes ya se dieron de baja) y [nombreEquipo] es el de nuestro
/// equipo.
DatosBoxScore construirBoxScore({
  required JuegoConTurnos juego,
  required List<String> orden,
  required Map<String, Jugador> jugadores,
  required String nombreEquipo,
}) {
  const CalculadoraEstadisticas calculadora = CalculadoraEstadisticas();
  final Marcador marcador = juego.marcador;

  // Última entrada con algo anotado (turnos o carreras del rival).
  int ultima = 0;
  for (final EventoTurno e in juego.eventos) {
    ultima = math.max(ultima, e.entrada);
  }
  for (final int entrada in marcador.rivalPorEntrada.keys) {
    ultima = math.max(ultima, entrada);
  }

  final LineaEntradas nuestra = LineaEntradas(
    nombre: nombreEquipo,
    porEntrada: marcador.nosotrosPorEntrada,
    total: marcador.nosotros,
    nuestro: true,
  );
  final LineaEntradas rival = LineaEntradas(
    nombre: juego.juego.rival,
    porEntrada: marcador.rivalPorEntrada,
    total: marcador.rival,
    nuestro: false,
  );

  final Map<String, EstadisticasResumen> stats = calculadora.porJugador(
    juego.eventos,
  );
  final Map<String, int> carreras = calculadora.carrerasAnotadasPorJugador(
    juego.eventos,
  );
  final List<String> ids = <String>[
    ...orden,
    for (final String id in stats.keys)
      if (!orden.contains(id)) id,
  ];
  final List<LineaBateador> bateadores = <LineaBateador>[
    for (final String id in ids)
      LineaBateador(
        nombre: jugadores[id]?.nombre ?? '—',
        alBat: stats[id]?.alBat ?? 0,
        hits: stats[id]?.hits ?? 0,
        carreras: carreras[id] ?? 0,
        impulsadas: stats[id]?.carrerasImpulsadas ?? 0,
        basesPorBolas: stats[id]?.basesPorBolas ?? 0,
        ponches: stats[id]?.ponches ?? 0,
      ),
  ];

  int suma(int Function(LineaBateador l) campo) =>
      bateadores.fold(0, (int a, LineaBateador l) => a + campo(l));

  // Solo quienes tienen al menos una, en el orden al bat.
  List<VecesDeJugador> quienes(int Function(EstadisticasResumen r) campo) =>
      <VecesDeJugador>[
        for (final String id in ids)
          if (stats[id] != null && campo(stats[id]!) > 0)
            (nombre: jugadores[id]?.nombre ?? '—', veces: campo(stats[id]!)),
      ];

  return DatosBoxScore(
    juego: juego.juego,
    nombreEquipo: nombreEquipo,
    marcador: marcador,
    entradas: math.max(juego.juego.entradasProgramadas, ultima),
    ultimaEntrada: ultima,
    // El visitante va arriba: si somos locales, primero el rival.
    lineas: juego.juego.somosLocales
        ? <LineaEntradas>[rival, nuestra]
        : <LineaEntradas>[nuestra, rival],
    bateadores: bateadores,
    totales: LineaBateador(
      nombre: '',
      alBat: suma((LineaBateador l) => l.alBat),
      hits: suma((LineaBateador l) => l.hits),
      carreras: suma((LineaBateador l) => l.carreras),
      impulsadas: suma((LineaBateador l) => l.impulsadas),
      basesPorBolas: suma((LineaBateador l) => l.basesPorBolas),
      ponches: suma((LineaBateador l) => l.ponches),
    ),
    sinTurnos: juego.eventos.isEmpty,
    golpeados: quienes((EstadisticasResumen r) => r.golpeados),
    elevadosSacrificio: quienes(
      (EstadisticasResumen r) => r.elevadosSacrificio,
    ),
    robos: quienes((EstadisticasResumen r) => r.robos),
    atrapadosRobando: quienes((EstadisticasResumen r) => r.atrapadoRobando),
  );
}
