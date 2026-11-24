import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/app/enrutador.dart';
import 'package:lineupiq/app/lineup_app.dart';
import 'package:lineupiq/app/proveedores.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/design_system/design_system.dart';

/// Base en memoria de la prueba en curso.
BaseDeDatos? _db;

/// Abre la app con una base en memoria y espera a que se asiente.
Future<BaseDeDatos> abrirApp(
  WidgetTester tester, {
  bool conEquipo = false,
}) async {
  final BaseDeDatos db = _db = BaseDeDatos(NativeDatabase.memory());

  if (conEquipo) {
    final ProviderContainer previo = ProviderContainer(
      overrides: [baseDeDatosProvider.overrideWithValue(db)],
    );
    await tester.runAsync(
      () => previo
          .read(equipoRepositorioProvider)
          .crear(nombre: 'Equipo Ejemplo', tipoJuego: TipoJuego.slowpitch),
    );
    previo.dispose();
  }

  await tester.pumpWidget(
    ProviderScope(
      overrides: [baseDeDatosProvider.overrideWithValue(db)],
      child: const LineupIqApp(),
    ),
  );
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
  return db;
}

/// Prueba de widgets con la app abierta. Al terminar desmonta el árbol *dentro*
/// de la prueba y deja correr los temporizadores de Drift (cierre de streams);
/// si no, Flutter los reporta como pendientes.
void testApp(String descripcion, Future<void> Function(WidgetTester) cuerpo) {
  testWidgets(descripcion, (WidgetTester tester) async {
    await cuerpo(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
    await tester.runAsync(() async => _db?.close());
    _db = null;
  });
}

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

    test('con equipo no se vuelve al primer uso ni a la carga', () {
      const AsyncValue<Object?> conEquipo = AsyncData<Object?>('equipo');
      expect(redirigir(conEquipo, Rutas.bienvenida), Rutas.inicio);
      expect(redirigir(conEquipo, Rutas.cargando), Rutas.inicio);
      expect(redirigir(conEquipo, Rutas.juegos), isNull);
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

    testApp('crear el equipo lleva a Inicio con las 5 pestañas', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester);

      await tester.enterText(find.byType(TextField), '  Halcones de Ejemplo ');
      await tester.tap(find.text('Slowpitch'));
      await tester.pump();
      await tester.tap(find.text('Crear equipo'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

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
      expect(find.text('Aquí verás tu próximo juego'), findsOneWidget);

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
