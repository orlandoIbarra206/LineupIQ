import 'dart:convert';
import 'dart:typed_data';

import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../captura/domain/marcador.dart';
import '../../estadisticas/domain/estadisticas_resumen.dart';
import 'csv.dart';

/// Todo lo que se exporta, ya leído de la base.
final class DatosParaExportar {
  const DatosParaExportar({
    required this.equipo,
    required this.jugadores,
    required this.idsJugadoresActivos,
    required this.juegos,
    required this.eventos,
    required this.carrerasRival,
  });

  final Equipo equipo;

  /// Todos los jugadores del equipo, también los dados de baja (sus turnos siguen
  /// en los juegos).
  final List<Jugador> jugadores;

  /// Quiénes siguen en el equipo. Un jugador dado de baja solo sale en la hoja
  /// de estadísticas si tiene turnos.
  final Set<String> idsJugadoresActivos;
  final List<Juego> juegos;

  /// Eventos de los juegos que ya empezaron.
  final List<EventoTurno> eventos;
  final List<CarreraRival> carrerasRival;
}

/// Un archivo CSV listo para compartir.
final class ArchivoCsv {
  const ArchivoCsv({required this.nombre, required this.contenido});

  final String nombre;
  final String contenido;

  Uint8List get bytes => Uint8List.fromList(utf8.encode(contenido));
}

/// Las tres hojas que se pueden exportar a una hoja de cálculo. Los datos son
/// los de la base: nada se calcula distinto que en la app (las estadísticas
/// salen de la misma [CalculadoraEstadisticas]).
///
/// Los encabezados van en español; los números con punto decimal y tres
/// decimales en los promedios. Un promedio sin datos queda vacío, nunca `0.000`.
abstract final class ExportacionCsv {
  static const CalculadoraEstadisticas _calculadora = CalculadoraEstadisticas();

  /// Una fila por jugador con sus totales de todos los juegos.
  static ArchivoCsv estadisticas(DatosParaExportar datos, DateTime hoy) {
    final Map<String, List<EventoTurno>> porJugador =
        <String, List<EventoTurno>>{};
    for (final EventoTurno e in datos.eventos) {
      porJugador.putIfAbsent(e.jugadorId, () => <EventoTurno>[]).add(e);
    }
    final Map<String, int> anotadas = _calculadora.carrerasAnotadasPorJugador(
      datos.eventos,
    );

    final List<List<Object?>> filas = <List<Object?>>[];
    for (final Jugador j in datos.jugadores) {
      final List<EventoTurno> propios = porJugador[j.id] ?? <EventoTurno>[];
      if (!datos.idsJugadoresActivos.contains(j.id) && propios.isEmpty) {
        continue;
      }
      final EstadisticasResumen r = _calculadora.calcular(propios);
      filas.add(<Object?>[
        j.nombre,
        j.numero,
        j.posicion.codigo,
        propios.map((EventoTurno e) => e.juegoId).toSet().length,
        r.alBat,
        r.hits,
        r.sencillos,
        r.dobles,
        r.triples,
        r.jonrones,
        r.basesPorBolas,
        r.ponches,
        r.outs,
        r.errores,
        r.golpeados,
        r.elevadosSacrificio,
        r.jugadasSeleccion,
        r.carrerasImpulsadas,
        anotadas[j.id] ?? 0,
        r.robos,
        r.atrapadoRobando,
        _promedio(r.avg),
        _promedio(r.obp),
        _promedio(r.slg),
        _promedio(r.ops),
      ]);
    }
    return ArchivoCsv(
      nombre: _nombre('estadisticas', hoy),
      contenido: Csv.armar(_encabezadosEstadisticas, filas),
    );
  }

  static const List<String> _encabezadosEstadisticas = <String>[
    'Jugador',
    'Número',
    'Posición',
    'Juegos con turnos',
    'Turnos oficiales (AB)',
    'Hits (H)',
    'Sencillos (1B)',
    'Dobles (2B)',
    'Triples (3B)',
    'Jonrones (HR)',
    'Bases por bolas (BB)',
    'Ponches (K)',
    'Outs',
    'Errores',
    'Golpeado (HBP)',
    'Elevado de sacrificio (SF)',
    'Jugada de selección (FC)',
    'Carreras impulsadas (CI)',
    'Carreras anotadas (CA)',
    'Bases robadas (SB)',
    'Atrapado robando (CS)',
    'AVG',
    'OBP',
    'SLG',
    'OPS',
  ];

  /// Una fila por juego, con el marcador de los que ya empezaron.
  static ArchivoCsv juegos(DatosParaExportar datos, DateTime hoy) {
    final List<Juego> ordenados = _porFecha(datos.juegos);
    final List<List<Object?>> filas = <List<Object?>>[];
    for (final Juego j in ordenados) {
      final bool conMarcador =
          j.estado == EstadoJuego.enCurso || j.estado == EstadoJuego.finalizado;
      final Marcador? m = conMarcador ? _marcador(datos, j.id) : null;
      filas.add(<Object?>[
        _fecha(j.fechaHora),
        _hora(j.fechaHora),
        j.rival,
        j.lugar,
        _categoria(j.categoria),
        _modalidad(j.tipoJuego),
        _estado(j.estado),
        j.somosLocales ? 'Local' : 'Visitante',
        j.entradasProgramadas,
        m?.nosotros,
        m?.rival,
        j.estado == EstadoJuego.finalizado && m != null
            ? _resultado(m.nosotros, m.rival)
            : null,
      ]);
    }
    return ArchivoCsv(
      nombre: _nombre('juegos', hoy),
      contenido: Csv.armar(_encabezadosJuegos, filas),
    );
  }

  static const List<String> _encabezadosJuegos = <String>[
    'Fecha',
    'Hora',
    'Rival',
    'Lugar',
    'Categoría',
    'Modalidad',
    'Estado',
    'Condición',
    'Entradas programadas',
    'Carreras nuestras',
    'Carreras del rival',
    'Resultado',
  ];

  /// Una fila por turno al bat o robo, en orden: la jugada a jugada completa.
  /// Con la fecha, el rival, la categoría y la modalidad en cada fila se puede
  /// filtrar y sumar como se quiera en la hoja de cálculo.
  static ArchivoCsv turnos(DatosParaExportar datos, DateTime hoy) {
    final Map<String, Juego> juegos = <String, Juego>{
      for (final Juego j in datos.juegos) j.id: j,
    };
    final Map<String, String> nombres = <String, String>{
      for (final Jugador j in datos.jugadores) j.id: j.nombre,
    };
    final List<Juego> ordenados = _porFecha(datos.juegos);
    final Map<String, int> posicion = <String, int>{
      for (int i = 0; i < ordenados.length; i++) ordenados[i].id: i,
    };
    final List<EventoTurno> eventos =
        datos.eventos
            .where((EventoTurno e) => juegos.containsKey(e.juegoId))
            .toList()
          ..sort((EventoTurno a, EventoTurno b) {
            final int porJuego = posicion[a.juegoId]!.compareTo(
              posicion[b.juegoId]!,
            );
            return porJuego != 0
                ? porJuego
                : a.secuencia.compareTo(b.secuencia);
          });

    final List<List<Object?>> filas = <List<Object?>>[
      for (final EventoTurno e in eventos)
        <Object?>[
          _fecha(juegos[e.juegoId]!.fechaHora),
          juegos[e.juegoId]!.rival,
          _categoria(juegos[e.juegoId]!.categoria),
          _modalidad(juegos[e.juegoId]!.tipoJuego),
          e.secuencia,
          e.entrada,
          e.mitad == Mitad.alta ? 'Alta' : 'Baja',
          nombres[e.jugadorId] ?? '(jugador no encontrado)',
          _resultadoTurno(e.resultado),
          e.outsAntes,
          e.outsGenerados,
          e.carrerasAnotadas,
          e.carrerasImpulsadas,
        ],
    ];
    return ArchivoCsv(
      nombre: _nombre('turnos', hoy),
      contenido: Csv.armar(_encabezadosTurnos, filas),
    );
  }

  static const List<String> _encabezadosTurnos = <String>[
    'Fecha',
    'Rival',
    'Categoría',
    'Modalidad',
    'Secuencia',
    'Entrada',
    'Mitad',
    'Jugador',
    'Resultado',
    'Outs antes',
    'Outs generados',
    'Carreras anotadas',
    'Carreras impulsadas',
  ];

  // --- Ayudas ------------------------------------------------------------------

  static Marcador _marcador(DatosParaExportar datos, String juegoId) =>
      Marcador.de(
        datos.eventos.where((EventoTurno e) => e.juegoId == juegoId),
        datos.carrerasRival.where((CarreraRival c) => c.juegoId == juegoId),
      );

  static List<Juego> _porFecha(List<Juego> juegos) =>
      List<Juego>.of(juegos)
        ..sort((Juego a, Juego b) => a.fechaHora.compareTo(b.fechaHora));

  static String? _promedio(double? valor) => valor?.toStringAsFixed(3);

  static String _nombre(String tipo, DateTime hoy) {
    final DateTime d = hoy.toLocal();
    return 'lineupiq-$tipo-${d.year}-${_dos(d.month)}-${_dos(d.day)}.csv';
  }

  static String _dos(int n) => n.toString().padLeft(2, '0');

  static String _fecha(DateTime f) {
    final DateTime d = f.toLocal();
    return '${d.year}-${_dos(d.month)}-${_dos(d.day)}';
  }

  static String _hora(DateTime f) {
    final DateTime d = f.toLocal();
    return '${_dos(d.hour)}:${_dos(d.minute)}';
  }

  static String _categoria(CategoriaJuego c) => switch (c) {
    CategoriaJuego.temporada => 'Temporada',
    CategoriaJuego.amistoso => 'Amistoso',
  };

  static String _modalidad(TipoJuego t) => switch (t) {
    TipoJuego.fastpitch => 'Fastpitch',
    TipoJuego.slowpitch => 'Slowpitch',
  };

  static String _estado(EstadoJuego e) => switch (e) {
    EstadoJuego.programado => 'Programado',
    EstadoJuego.enCurso => 'En curso',
    EstadoJuego.finalizado => 'Finalizado',
    EstadoJuego.cancelado => 'Cancelado',
  };

  static String _resultado(int nosotros, int rival) => nosotros > rival
      ? 'Ganado'
      : nosotros < rival
      ? 'Perdido'
      : 'Empatado';

  static String _resultadoTurno(TipoResultado r) => switch (r) {
    TipoResultado.sencillo => 'Sencillo',
    TipoResultado.doble => 'Doble',
    TipoResultado.triple => 'Triple',
    TipoResultado.homerun => 'Jonrón',
    TipoResultado.basePorBolas => 'Base por bolas',
    TipoResultado.ponche => 'Ponche',
    TipoResultado.out => 'Out',
    TipoResultado.error => 'Error',
    TipoResultado.bateadorGolpeado => 'Bateador golpeado',
    TipoResultado.elevadoSacrificio => 'Elevado de sacrificio',
    TipoResultado.jugadaSeleccion => 'Jugada de selección',
    TipoResultado.roboDeBase => 'Base robada',
    TipoResultado.atrapadoRobando => 'Atrapado robando',
  };
}
