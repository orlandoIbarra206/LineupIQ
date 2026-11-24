import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/features/captura/domain/marcador.dart';
import 'package:lineupiq/features/estadisticas/domain/juego_con_turnos.dart';
import 'package:lineupiq/features/exportar/domain/textos_box_score.dart';
import 'package:lineupiq/features/juegos/domain/box_score.dart';

import 'eventos.dart';

/// Un juego terminado de ejemplo: Halcones (locales) ganan 2 a 1 a Cuervos.
///
/// Ana jonrón y sencillo, Beto jonrón y ponche, Carla ponche y sencillo, Dani
/// out y base por bolas. El rival anotó una carrera en la 2.ª entrada.
DatosBoxScore datosDeEjemplo({
  int entradasProgramadas = 7,
  bool locales = true,
  bool conTurnos = true,

  /// Añade un golpeado (Ana) y un elevado de sacrificio (Beto) al final: el
  /// marcador pasa a 3 – 1.
  bool conGolpeados = false,
}) {
  final Juego juego = Juego(
    id: 'juego',
    equipoId: 'equipo',
    categoria: CategoriaJuego.temporada,
    tipoJuego: TipoJuego.slowpitch,
    rival: 'Cuervos',
    fechaHora: DateTime(2026, 6, 6, 18),
    lugar: 'Campo 2',
    estado: EstadoJuego.finalizado,
    somosLocales: locales,
    entradasProgramadas: entradasProgramadas,
    bateadoresEnOrden: 9,
  );
  final List<EventoTurno> eventos = conTurnos
      ? simular(<Turno>[
          ('ana', TipoResultado.homerun),
          ('beto', TipoResultado.homerun),
          ('carla', TipoResultado.ponche),
          ('dani', TipoResultado.out),
          ('ana', TipoResultado.sencillo),
          ('beto', TipoResultado.ponche),
          ('carla', TipoResultado.sencillo),
          ('dani', TipoResultado.basePorBolas),
          if (conGolpeados) ...<Turno>[
            ('ana', TipoResultado.bateadorGolpeado),
            ('beto', TipoResultado.elevadoSacrificio),
          ],
        ], mitad: juego.nuestraMitad).eventos
      : const <EventoTurno>[];
  const List<CarreraRival> rival = <CarreraRival>[
    CarreraRival(juegoId: 'juego', entrada: 2, carreras: 1),
  ];
  final Map<String, Jugador> jugadores = <String, Jugador>{
    for (final (String id, String nombre) in <(String, String)>[
      ('ana', 'Ana Ejemplo'),
      ('beto', 'Beto Ejemplo'),
      ('carla', 'Carla Ejemplo'),
      ('dani', 'Dani Ejemplo'),
    ])
      id: Jugador(
        id: id,
        equipoId: 'equipo',
        nombre: nombre,
        posicion: Posicion.shortstop,
      ),
  };
  return construirBoxScore(
    juego: JuegoConTurnos(
      juego: juego,
      eventos: eventos,
      marcador: Marcador.de(eventos, rival),
    ),
    orden: <String>['ana', 'beto', 'carla', 'dani'],
    jugadores: jugadores,
    nombreEquipo: 'Halcones de Ejemplo',
  );
}

/// Los textos en español que acompañan a [datosDeEjemplo].
TextosBoxScore textosDeEjemplo(DatosBoxScore datos) => TextosBoxScore(
  titulo: 'Halcones de Ejemplo ${datos.nosotros} – ${datos.rival} Cuervos',
  detalle: 'sáb, 6 jun · 18:00 · Campo 2 · Temporada · Slowpitch',
  resultado: datos.nosotros > datos.rival
      ? 'Ganado'
      : datos.nosotros < datos.rival
      ? 'Perdido'
      : 'Empate',
  marcadorPorEntrada: 'Marcador por entrada',
  boxScore: 'Box score',
  bateador: 'Bateador',
  alBat: 'AB',
  hits: 'H',
  carreras: 'R',
  impulsadas: 'RBI',
  basesPorBolas: 'BB',
  ponches: 'K',
  total: 'T',
  totales: 'Totales',
  sinTurnos: 'Todavía no hay turnos anotados.',
  pie: 'Hecho con LineupIQ',
  notas: <String>[
    if (datos.golpeados.isNotEmpty)
      'Golpeados (HBP): ${datos.golpeados.map((v) => v.nombre).join(', ')}',
    if (datos.elevadosSacrificio.isNotEmpty)
      'Elevados de sacrificio (SF): '
          '${datos.elevadosSacrificio.map((v) => v.nombre).join(', ')}',
  ].join(' · '),
);
