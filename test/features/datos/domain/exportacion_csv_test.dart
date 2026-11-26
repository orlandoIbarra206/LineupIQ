import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/features/datos/domain/csv.dart';
import 'package:lineupiq/features/datos/domain/exportacion_csv.dart';

import '../../../support/eventos.dart';

Juego juego(
  String id, {
  String rival = 'Tigres',
  EstadoJuego estado = EstadoJuego.finalizado,
  DateTime? fecha,
  CategoriaJuego categoria = CategoriaJuego.temporada,
}) => Juego(
  id: id,
  equipoId: 'e',
  categoria: categoria,
  tipoJuego: TipoJuego.slowpitch,
  rival: rival,
  fechaHora: fecha ?? DateTime.utc(2026, 6, 6, 18),
  estado: estado,
  somosLocales: true,
  entradasProgramadas: 7,
  bateadoresEnOrden: 10,
  lugar: 'Campo 2, norte',
);

const Jugador luis = Jugador(
  id: 'luis',
  equipoId: 'e',
  nombre: 'Luis Pérez',
  posicion: Posicion.shortstop,
  numero: 7,
);
const Jugador sinTurnos = Jugador(
  id: 'sin',
  equipoId: 'e',
  nombre: 'Sin Turnos',
  posicion: Posicion.pitcher,
);
const Jugador bajaConTurnos = Jugador(
  id: 'baja',
  equipoId: 'e',
  nombre: 'Ex Jugador',
  posicion: Posicion.catcher,
);
const Jugador bajaSinTurnos = Jugador(
  id: 'baja2',
  equipoId: 'e',
  nombre: 'Baja Sin Turnos',
  posicion: Posicion.catcher,
);

/// Líneas del CSV sin la marca de UTF-8, sin la última vacía.
List<String> lineas(String csv) => csv
    .replaceFirst(Csv.marcaUtf8, '')
    .split('\r\n')
    .where((String l) => l.isNotEmpty)
    .toList();

void main() {
  final DateTime hoy = DateTime(2026, 11, 26, 10);

  group('Csv', () {
    test('lleva la marca de UTF-8 y saltos de línea de Windows', () {
      final String csv = Csv.armar(
        <String>['A', 'B'],
        <List<Object?>>[
          <Object?>[1, 'x'],
        ],
      );

      expect(csv, '﻿A,B\r\n1,x\r\n');
    });

    test('las comas, comillas y saltos de línea van entre comillas', () {
      expect(Csv.celda('Campo 2, norte'), '"Campo 2, norte"');
      expect(Csv.celda('dijo "hola"'), '"dijo ""hola"""');
      expect(Csv.celda('a\nb'), '"a\nb"');
      expect(Csv.celda(null), '');
      expect(Csv.celda(3), '3');
      expect(Csv.celda('Ñandú'), 'Ñandú');
    });

    test('un texto que parecería una fórmula se vuelve texto', () {
      expect(Csv.celda('=SUMA(A1:A2)'), "'=SUMA(A1:A2)");
      expect(Csv.celda('+52 55'), "'+52 55");
      expect(Csv.celda('-cmd'), "'-cmd");
      expect(Csv.celda('@usuario'), "'@usuario");
      // Los números reales no se tocan.
      expect(Csv.celda(-1), '-1');
    });
  });

  group('estadísticas de jugadores', () {
    test('una fila por jugador, con los mismos totales que la app', () {
      final DatosParaExportar datos = DatosParaExportar(
        equipo: const Equipo(
          id: 'e',
          nombre: 'Halcones',
          tipoJuego: TipoJuego.slowpitch,
        ),
        jugadores: const <Jugador>[luis, sinTurnos],
        idsJugadoresActivos: <String>{'luis', 'sin'},
        juegos: <Juego>[juego('j1')],
        eventos: <EventoTurno>[
          eventoSimple(
            TipoResultado.sencillo,
            jugadorId: 'luis',
            impulsadas: 1,
          ),
          eventoSimple(TipoResultado.ponche, jugadorId: 'luis', secuencia: 2),
          eventoSimple(
            TipoResultado.basePorBolas,
            jugadorId: 'luis',
            secuencia: 3,
          ),
          eventoSimple(
            TipoResultado.roboDeBase,
            jugadorId: 'luis',
            secuencia: 4,
          ),
        ],
        carrerasRival: const <CarreraRival>[],
      );

      final ArchivoCsv archivo = ExportacionCsv.estadisticas(datos, hoy);
      final List<String> filas = lineas(archivo.contenido);

      expect(archivo.nombre, 'lineupiq-estadisticas-2026-11-26.csv');
      expect(filas.first, startsWith('Jugador,Número,Posición,'));
      expect(filas, hasLength(3)); // encabezado + 2 jugadores
      // Luis: 3 apariciones, 2 turnos oficiales (la base por bolas no cuenta),
      // 1 hit, 1 ponche, 1 base por bolas, 1 carrera impulsada, 1 robo.
      expect(
        filas[1],
        'Luis Pérez,7,SS,1,2,1,1,0,0,0,1,1,0,0,0,0,0,1,0,1,0,'
        '0.500,0.667,0.500,1.167',
      );
      // Sin turnos: todo en cero y los promedios vacíos (nunca ".000").
      expect(filas[2], 'Sin Turnos,,P,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,,,,');
    });

    test('un jugador dado de baja solo sale si tiene turnos', () {
      final DatosParaExportar datos = DatosParaExportar(
        equipo: const Equipo(
          id: 'e',
          nombre: 'Halcones',
          tipoJuego: TipoJuego.slowpitch,
        ),
        jugadores: const <Jugador>[luis, bajaConTurnos, bajaSinTurnos],
        idsJugadoresActivos: <String>{'luis'},
        juegos: <Juego>[juego('j1')],
        eventos: <EventoTurno>[
          eventoSimple(TipoResultado.out, jugadorId: 'baja'),
        ],
        carrerasRival: const <CarreraRival>[],
      );

      final String csv = ExportacionCsv.estadisticas(datos, hoy).contenido;

      expect(csv, contains('Luis Pérez'));
      expect(csv, contains('Ex Jugador'));
      expect(csv, isNot(contains('Baja Sin Turnos')));
    });

    test('un nombre que parece fórmula no se ejecuta al abrir la hoja', () {
      final DatosParaExportar datos = DatosParaExportar(
        equipo: const Equipo(
          id: 'e',
          nombre: 'Halcones',
          tipoJuego: TipoJuego.slowpitch,
        ),
        jugadores: const <Jugador>[
          Jugador(
            id: 'x',
            equipoId: 'e',
            nombre: '=HYPERLINK("http://malo")',
            posicion: Posicion.pitcher,
          ),
        ],
        idsJugadoresActivos: <String>{'x'},
        juegos: const <Juego>[],
        eventos: const <EventoTurno>[],
        carrerasRival: const <CarreraRival>[],
      );

      final String csv = ExportacionCsv.estadisticas(datos, hoy).contenido;

      expect(csv, contains('''"'=HYPERLINK(""http://malo"")"'''));
    });
  });

  group('juegos y marcadores', () {
    test('el marcador sale de los eventos y de las carreras del rival', () {
      final DatosParaExportar datos = DatosParaExportar(
        equipo: const Equipo(
          id: 'e',
          nombre: 'Halcones',
          tipoJuego: TipoJuego.slowpitch,
        ),
        jugadores: const <Jugador>[luis],
        idsJugadoresActivos: <String>{'luis'},
        juegos: <Juego>[
          // Fuera de orden a propósito: la hoja sale por fecha.
          juego(
            'j2',
            rival: 'Leones',
            estado: EstadoJuego.programado,
            fecha: DateTime.utc(2026, 7, 1, 18),
          ),
          juego('j1'),
        ],
        eventos: <EventoTurno>[
          eventoSimple(
            TipoResultado.homerun,
            jugadorId: 'luis',
            juegoId: 'j1',
            anotadas: 3,
            impulsadas: 3,
          ),
        ],
        carrerasRival: const <CarreraRival>[
          CarreraRival(juegoId: 'j1', entrada: 1, carreras: 1),
        ],
      );

      final List<String> filas = lineas(
        ExportacionCsv.juegos(datos, hoy).contenido,
      );

      expect(filas, hasLength(3));
      expect(
        filas[0],
        'Fecha,Hora,Rival,Lugar,Categoría,Modalidad,Estado,Condición,'
        'Entradas programadas,Carreras nuestras,Carreras del rival,Resultado',
      );
      // El campo con coma va entre comillas; 3 a 1 es un juego ganado.
      expect(
        filas[1],
        endsWith(
          ',Tigres,"Campo 2, norte",Temporada,Slowpitch,'
          'Finalizado,Local,7,3,1,Ganado',
        ),
      );
      // Un juego programado no tiene marcador ni resultado.
      expect(
        filas[2],
        endsWith(
          ',Leones,"Campo 2, norte",Temporada,Slowpitch,'
          'Programado,Local,7,,,',
        ),
      );
    });

    test('un empate y una derrota se distinguen', () {
      DatosParaExportar con(int nuestras, int rival) => DatosParaExportar(
        equipo: const Equipo(
          id: 'e',
          nombre: 'Halcones',
          tipoJuego: TipoJuego.slowpitch,
        ),
        jugadores: const <Jugador>[luis],
        idsJugadoresActivos: <String>{'luis'},
        juegos: <Juego>[juego('j1')],
        eventos: <EventoTurno>[
          if (nuestras > 0)
            eventoSimple(
              TipoResultado.homerun,
              jugadorId: 'luis',
              juegoId: 'j1',
              anotadas: nuestras,
            ),
        ],
        carrerasRival: <CarreraRival>[
          CarreraRival(juegoId: 'j1', entrada: 1, carreras: rival),
        ],
      );

      expect(
        lineas(ExportacionCsv.juegos(con(2, 2), hoy).contenido)[1],
        endsWith(',2,2,Empatado'),
      );
      expect(
        lineas(ExportacionCsv.juegos(con(0, 4), hoy).contenido)[1],
        endsWith(',0,4,Perdido'),
      );
    });
  });

  group('turnos al bat', () {
    test('cada turno y cada robo, en orden de juego y secuencia', () {
      final DatosParaExportar datos = DatosParaExportar(
        equipo: const Equipo(
          id: 'e',
          nombre: 'Halcones',
          tipoJuego: TipoJuego.slowpitch,
        ),
        jugadores: const <Jugador>[luis],
        idsJugadoresActivos: <String>{'luis'},
        juegos: <Juego>[
          juego('j2', rival: 'Leones', fecha: DateTime.utc(2026, 7, 1, 18)),
          juego('j1', categoria: CategoriaJuego.amistoso),
        ],
        eventos: <EventoTurno>[
          eventoSimple(
            TipoResultado.doble,
            jugadorId: 'luis',
            juegoId: 'j2',
            impulsadas: 2,
          ),
          eventoSimple(
            TipoResultado.roboDeBase,
            jugadorId: 'luis',
            juegoId: 'j1',
            secuencia: 2,
          ),
          eventoSimple(
            TipoResultado.sencillo,
            jugadorId: 'luis',
            juegoId: 'j1',
          ),
        ],
        carrerasRival: const <CarreraRival>[],
      );

      final ArchivoCsv archivo = ExportacionCsv.turnos(datos, hoy);
      final List<String> filas = lineas(archivo.contenido);

      expect(archivo.nombre, 'lineupiq-turnos-2026-11-26.csv');
      expect(filas, hasLength(4));
      // Primero el juego más antiguo (j1) por secuencia; luego j2.
      expect(
        filas[1],
        contains('Tigres,Amistoso,Slowpitch,1,1,Alta,Luis Pérez,Sencillo'),
      );
      expect(filas[2], contains(',2,1,Alta,Luis Pérez,Base robada,'));
      expect(
        filas[3],
        contains(
          'Leones,Temporada,Slowpitch,1,1,Alta,Luis Pérez,Doble,0,0,0,2',
        ),
      );
    });
  });
}
