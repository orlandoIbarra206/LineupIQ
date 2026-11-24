import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/features/captura/domain/marcador.dart';
import 'package:lineupiq/features/estadisticas/domain/juego_con_turnos.dart';
import 'package:lineupiq/features/exportar/domain/formato_exportacion.dart';
import 'package:lineupiq/features/juegos/domain/box_score.dart';

DatosBoxScore datosContraRival(String rival, DateTime fecha) {
  final Juego juego = Juego(
    id: 'j',
    equipoId: 'e',
    categoria: CategoriaJuego.temporada,
    tipoJuego: TipoJuego.slowpitch,
    rival: rival,
    fechaHora: fecha,
    estado: EstadoJuego.finalizado,
    somosLocales: true,
    entradasProgramadas: 7,
    bateadoresEnOrden: 9,
  );
  return construirBoxScore(
    juego: JuegoConTurnos(
      juego: juego,
      eventos: const <EventoTurno>[],
      marcador: Marcador.de(const <EventoTurno>[], const <CarreraRival>[]),
    ),
    orden: const <String>[],
    jugadores: const <String, Jugador>{},
    nombreEquipo: 'Halcones',
  );
}

void main() {
  group('FormatoExportacion', () {
    test('cada formato lleva su extensión y su tipo', () {
      expect(FormatoExportacion.imagen.extension, 'png');
      expect(FormatoExportacion.imagen.tipoMime, 'image/png');
      expect(FormatoExportacion.pdf.extension, 'pdf');
      expect(FormatoExportacion.pdf.tipoMime, 'application/pdf');
    });
  });

  group('nombreArchivoBoxScore', () {
    final DateTime fecha = DateTime(2026, 6, 6, 18);

    test('lleva el rival, la fecha y la extensión', () {
      expect(
        nombreArchivoBoxScore(
          datosContraRival('Cuervos', fecha),
          FormatoExportacion.imagen,
        ),
        'box-score-cuervos-2026-06-06.png',
      );
      expect(
        nombreArchivoBoxScore(
          datosContraRival('Cuervos', fecha),
          FormatoExportacion.pdf,
        ),
        'box-score-cuervos-2026-06-06.pdf',
      );
    });

    test('quita acentos y símbolos del nombre del rival', () {
      expect(
        nombreArchivoBoxScore(
          datosContraRival('Águilas del Pacífico #1 / Ñandúes', fecha),
          FormatoExportacion.pdf,
        ),
        'box-score-aguilas-del-pacifico-1-nandues-2026-06-06.pdf',
      );
    });

    test('si el nombre no deja ni una letra, usa "juego"', () {
      expect(
        nombreArchivoBoxScore(
          datosContraRival('???', fecha),
          FormatoExportacion.imagen,
        ),
        'box-score-juego-2026-06-06.png',
      );
    });

    test('la fecha lleva ceros a la izquierda', () {
      expect(
        nombreArchivoBoxScore(
          datosContraRival('A', DateTime(2026, 1, 5, 12)),
          FormatoExportacion.imagen,
        ),
        'box-score-a-2026-01-05.png',
      );
    });
  });
}
