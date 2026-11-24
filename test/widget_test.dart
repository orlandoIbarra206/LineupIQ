import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/app/enrutador.dart';
import 'package:lineupiq/app/rutas.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/design_system/design_system.dart';

import 'support/app_de_pruebas.dart';

void main() {
  group('redirigir', () {
    test('mientras abre la base va a la pantalla de carga', () {
      expect(
        redirigir(const AsyncLoading<Object?>(), Rutas.inicio),
        Rutas.cargando,
      );
      expect(redirigir(const AsyncLoading<Object?>(), Rutas.cargando), isNull);
    });

    test('si la base falla va a la pantalla de error', () {
      final AsyncValue<Object?> error = AsyncError<Object?>(
        StateError('x'),
        StackTrace.empty,
      );
      expect(redirigir(error, Rutas.inicio), Rutas.error);
      expect(redirigir(error, Rutas.error), isNull);
    });

    test('sin equipo todo lleva al primer uso', () {
      const AsyncValue<Object?> sinEquipo = AsyncData<Object?>(null);
      expect(redirigir(sinEquipo, Rutas.inicio), Rutas.bienvenida);
      expect(redirigir(sinEquipo, Rutas.juegos), Rutas.bienvenida);
      expect(redirigir(sinEquipo, Rutas.bienvenida), isNull);
    });

    test('con equipo el primer uso termina en Equipo y la carga en Inicio', () {
      const AsyncValue<Object?> conEquipo = AsyncData<Object?>('equipo');
      expect(redirigir(conEquipo, Rutas.bienvenida), Rutas.equipo);
      expect(redirigir(conEquipo, Rutas.cargando), Rutas.inicio);
      expect(redirigir(conEquipo, Rutas.error), Rutas.inicio);
      expect(redirigir(conEquipo, Rutas.juegos), isNull);
      expect(redirigir(conEquipo, Rutas.jugadorNuevo), isNull);
    });
  });

  group('flujo de la app', () {
    testApp('sin equipo arranca en "Crea tu equipo"', (tester) async {
      await abrirApp(tester);

      expect(find.text('Crea tu equipo'), findsOneWidget);
      expect(find.text('Crear equipo'), findsOneWidget);
      // Sin datos de ejemplo ni barra de pestañas todavía.
      expect(find.byType(LiqNavBar), findsNothing);
    });

    testApp('un nombre vacío muestra el error y no crea nada', (tester) async {
      final BaseDeDatos db = await abrirApp(tester);

      await tester.tap(find.text('Crear equipo'));
      await tester.pumpAndSettle();

      expect(find.text('Escribe el nombre del equipo.'), findsOneWidget);
      expect(find.text('Crea tu equipo'), findsOneWidget);
      expect(await tester.runAsync(() => db.select(db.equipos).get()), isEmpty);
    });

    testApp('crear el equipo lleva a Equipo, que guía a agregar jugadores', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester);

      await tester.enterText(find.byType(TextField), '  Halcones de Ejemplo ');
      await tester.tap(find.text('Slowpitch'));
      await tester.pump();
      await tester.tap(find.text('Crear equipo'));
      await esperarDatos(tester);

      for (final String etiqueta in <String>[
        'Inicio',
        'Juegos',
        'Equipo',
        'Stats',
        'Lineup',
      ]) {
        expect(
          find.descendant(
            of: find.byType(LiqNavBar),
            matching: find.text(etiqueta),
          ),
          findsOneWidget,
          reason: etiqueta,
        );
      }
      // Aterriza en Equipo: nombre del equipo, modalidad y la acción siguiente.
      expect(find.text('Halcones de Ejemplo'), findsOneWidget);
      expect(find.text('Slowpitch'), findsOneWidget);
      expect(find.text('Tu equipo no tiene jugadores'), findsOneWidget);
      expect(find.text('Agregar jugador'), findsOneWidget);

      final List<EquipoFila> equipos = (await tester.runAsync(
        () => db.select(db.equipos).get(),
      ))!;
      expect(equipos, hasLength(1));
      expect(equipos.single.nombre, 'Halcones de Ejemplo'); // sin espacios
      expect(equipos.single.tipoJuego, 'SLOWPITCH');
    });

    testApp('con equipo ya creado abre directo en Inicio', (tester) async {
      await abrirApp(tester, conEquipo: true);

      expect(find.text('Crea tu equipo'), findsNothing);
      expect(find.text('Aquí verás tu próximo juego'), findsOneWidget);
    });

    testApp('cambiar de pestaña muestra el estado vacío de cada una', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);

      final Map<String, String> pestanas = <String, String>{
        'Juegos': 'Todavía no hay juegos',
        'Equipo': 'Tu equipo no tiene jugadores',
        'Stats': 'Sin estadísticas todavía',
        'Lineup': 'Sin orden al bat',
        'Inicio': 'Aquí verás tu próximo juego',
      };
      for (final MapEntry<String, String> e in pestanas.entries) {
        await tester.tap(
          find.descendant(
            of: find.byType(LiqNavBar),
            matching: find.text(e.key),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(e.value), findsOneWidget, reason: e.key);
      }
    });
  });
}
