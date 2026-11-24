import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/features/inicio/domain/inicio.dart';

Juego juego(String id, DateTime fecha, EstadoJuego estado) => Juego(
  id: id,
  equipoId: 'equipo',
  categoria: CategoriaJuego.temporada,
  tipoJuego: TipoJuego.slowpitch,
  rival: id,
  fechaHora: fecha,
  estado: estado,
  somosLocales: true,
  entradasProgramadas: 7,
  bateadoresEnOrden: 9,
);

void main() {
  group('saludoPara', () {
    test('cambia de la mañana a la tarde y a la noche', () {
      Saludo en(int hora) => saludoPara(DateTime(2026, 6, 3, hora));

      expect(en(5), Saludo.manana);
      expect(en(11), Saludo.manana);
      expect(en(12), Saludo.tarde);
      expect(en(18), Saludo.tarde);
      expect(en(19), Saludo.noche);
      expect(en(23), Saludo.noche);
      // La madrugada todavía es "noche".
      expect(en(0), Saludo.noche);
      expect(en(4), Saludo.noche);
    });
  });

  group('elegirProximoJuego', () {
    final DateTime ahora = DateTime(2026, 6, 10, 15);

    test('sin juegos o solo con juegos que ya acabaron no hay próximo', () {
      expect(elegirProximoJuego(const <Juego>[], ahora), isNull);
      expect(
        elegirProximoJuego(<Juego>[
          juego('a', DateTime(2026, 6, 12), EstadoJuego.finalizado),
          juego('b', DateTime(2026, 6, 13), EstadoJuego.cancelado),
        ], ahora),
        isNull,
      );
    });

    test('elige el programado más próximo, no el más lejano', () {
      final Juego? j = elegirProximoJuego(<Juego>[
        juego('lejano', DateTime(2026, 6, 30), EstadoJuego.programado),
        juego('cercano', DateTime(2026, 6, 12), EstadoJuego.programado),
        juego('pasado', DateTime(2026, 6, 1), EstadoJuego.programado),
      ], ahora);

      expect(j?.id, 'cercano');
    });

    test(
      'un juego de hoy más temprano que la hora actual sigue siendo el próximo',
      () {
        final Juego? j = elegirProximoJuego(<Juego>[
          juego('hoy', DateTime(2026, 6, 10, 9), EstadoJuego.programado),
          juego('manana', DateTime(2026, 6, 11, 9), EstadoJuego.programado),
        ], ahora);

        expect(j?.id, 'hoy');
      },
    );

    test('un juego en curso gana a cualquier programado', () {
      final Juego? j = elegirProximoJuego(<Juego>[
        juego('programado', DateTime(2026, 6, 11), EstadoJuego.programado),
        juego('viejo', DateTime(2026, 6, 1), EstadoJuego.enCurso),
        juego('reciente', DateTime(2026, 6, 9), EstadoJuego.enCurso),
      ], ahora);

      expect(j?.id, 'reciente');
    });

    test('si solo quedan programados pasados, ofrece el más reciente', () {
      final Juego? j = elegirProximoJuego(<Juego>[
        juego('viejo', DateTime(2026, 5, 1), EstadoJuego.programado),
        juego('reciente', DateTime(2026, 6, 5), EstadoJuego.programado),
      ], ahora);

      expect(j?.id, 'reciente');
    });
  });
}
