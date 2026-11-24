import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';

import '../../../support/app_de_pruebas.dart';
import '../../../support/temporada_de_ejemplo.dart';

Finder dentroDe(String clave, String texto) => find.descendant(
  of: find.byKey(ValueKey<String>(clave)),
  matching: find.text(texto),
);

void main() {
  testApp('saluda al coach según la hora', (tester) async {
    await abrirApp(tester, conEquipo: true);

    final Finder saludo = find.byWidgetPredicate(
      (Widget w) =>
          w is Text &&
          const <String>{
            'Buenos días, coach',
            'Buenas tardes, coach',
            'Buenas noches, coach',
          }.contains(w.data),
    );
    expect(saludo, findsOneWidget);
  });

  group('próximo juego', () {
    testApp('sin juegos explica qué verá aquí y ofrece programar el primero', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);

      expect(find.text('Aquí verás tu próximo juego'), findsOneWidget);
      // Sin turnos tampoco hay números clave que mostrar.
      expect(find.byKey(const ValueKey<String>('inicio-record')), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('programar-juego')));
      await tester.pumpAndSettle();
      expect(find.text('Configura el próximo encuentro'), findsOneWidget);
    });

    testApp('muestra el próximo juego y "Anotar juego" abre la captura', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final Jugador ana = await sembrarJugador(tester, db, nombre: 'Ana');
      await sembrarJuego(
        tester,
        db,
        rival: 'Cuervos',
        lugar: 'Campo 2',
        asistencia: <String, bool>{ana.id: true},
        orden: <String>[ana.id],
      );
      await esperarDatos(tester);

      expect(find.text('PRÓXIMO JUEGO'), findsOneWidget);
      expect(dentroDe('proximo-juego', 'vs Cuervos'), findsOneWidget);
      expect(dentroDe('proximo-juego', 'Campo 2'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('anotar-juego')));
      await esperarDatos(tester);

      // Lo inició y abrió la captura.
      expect(find.text('Entrada 1, baja'), findsOneWidget);
    });

    testApp('sin orden al bat, "Anotar juego" explica qué falta', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarJuego(tester, db, rival: 'Cuervos');
      await esperarDatos(tester);

      await tester.tap(find.byKey(const ValueKey<String>('anotar-juego')));
      await esperarDatos(tester);

      expect(find.text('Falta el orden al bat'), findsOneWidget);
      expect(find.text('Entrada 1, baja'), findsNothing);
    });

    testApp('un juego en curso se retoma desde Inicio', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final Jugador ana = await sembrarJugador(tester, db, nombre: 'Ana');
      await sembrarJuego(
        tester,
        db,
        rival: 'Cuervos',
        asistencia: <String, bool>{ana.id: true},
        orden: <String>[ana.id],
        estado: EstadoJuego.enCurso,
      );
      await esperarDatos(tester);

      expect(find.text('JUEGO EN CURSO'), findsOneWidget);
      expect(find.text('PRÓXIMO JUEGO'), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('anotar-juego')));
      await esperarDatos(tester);
      expect(find.text('Entrada 1, baja'), findsOneWidget);
    });

    testApp('ofrece el programado más próximo, no el más lejano', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarJuego(
        tester,
        db,
        rival: 'Lejanos',
        fechaHora: DateTime.now().add(const Duration(days: 30)),
      );
      await sembrarJuego(
        tester,
        db,
        rival: 'Cercanos',
        fechaHora: DateTime.now().add(const Duration(days: 2)),
      );
      await esperarDatos(tester);

      expect(dentroDe('proximo-juego', 'vs Cercanos'), findsOneWidget);
      expect(find.text('vs Lejanos'), findsNothing);
    });
  });

  group('números clave', () {
    testApp('muestra récord, AVG, OPS, el líder y el último juego', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarTemporada(tester, db);
      await esperarDatos(tester);

      expect(find.text('TEMPORADA'), findsOneWidget);
      expect(valorDeMetrica(tester, 'inicio-record'), '1-1');
      expect(valorDeMetrica(tester, 'inicio-avg'), '.250');
      expect(valorDeMetrica(tester, 'inicio-ops'), '.750');

      expect(dentroDe('inicio-lider', 'Ana Ejemplo'), findsOneWidget);
      expect(dentroDe('inicio-lider', '.750'), findsOneWidget);

      // El último juego es el de Tigres, que se perdió 0 a 2.
      await mostrar(
        tester,
        find.byKey(const ValueKey<String>('inicio-ultimo-juego')),
      );
      expect(dentroDe('inicio-ultimo-juego', 'vs Tigres'), findsOneWidget);
      expect(dentroDe('inicio-ultimo-juego', 'Perdido'), findsOneWidget);
      expect(dentroDe('inicio-ultimo-juego', '0 – 2'), findsOneWidget);
      expect(
        dentroDe('inicio-ultimo-juego', 'Más hits: Ana Ejemplo, 2 de 2'),
        findsOneWidget,
      );
    });

    testApp('tocar el último juego abre su detalle con el box score', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarTemporada(tester, db);
      await esperarDatos(tester);
      await mostrar(
        tester,
        find.byKey(const ValueKey<String>('inicio-ultimo-juego')),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('inicio-ultimo-juego')),
      );
      await tester.pumpAndSettle();
      await esperarDatos(tester);

      expect(find.text('vs Tigres'), findsWidgets);
      expect(find.text('MARCADOR POR ENTRADA'), findsOneWidget);
    });

    testApp('sin nadie con tres turnos, el líder lo explica', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final Jugador ana = await sembrarJugador(tester, db, nombre: 'Ana');
      final Juego juego = await sembrarJuego(
        tester,
        db,
        rival: 'Cuervos',
        asistencia: <String, bool>{ana.id: true},
        orden: <String>[ana.id],
        estado: EstadoJuego.enCurso,
      );
      // Dos turnos con un hit: .500, pero con muy pocos turnos para ser líder.
      await sembrarTurnos(tester, db, juego, <(String, TipoResultado)>[
        (ana.id, TipoResultado.sencillo),
        (ana.id, TipoResultado.ponche),
      ]);
      await esperarDatos(tester);

      expect(valorDeMetrica(tester, 'inicio-avg'), '.500');
      expect(
        find.text(
          'Nadie llega todavía a 3 turnos al bat. Los promedios con menos '
          'turnos engañan.',
        ),
        findsOneWidget,
      );
      // Mientras el juego sigue en curso no hay récord que mostrar.
      expect(valorDeMetrica(tester, 'inicio-record'), '—');
    });

    testApp('el filtro de Stats se refleja en los números de Inicio', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarTemporada(tester, db);
      await irAPestana(tester, 'Stats');
      await tester.tap(find.text('Amistosos'));
      await tester.pumpAndSettle();

      await irAPestana(tester, 'Inicio');
      expect(find.text('AMISTOSOS'), findsOneWidget);
      // Sin amistosos jugados no hay récord ni promedios, pero tampoco ".000".
      expect(valorDeMetrica(tester, 'inicio-record'), '—');
      expect(valorDeMetrica(tester, 'inicio-avg'), '—');
    });
  });
}
