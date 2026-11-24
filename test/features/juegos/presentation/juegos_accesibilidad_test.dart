import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/design_system/design_system.dart';

import '../../../support/app_de_pruebas.dart';

/// Áreas táctiles (Android 48 dp, iOS 44 dp) y etiquetas en cada pantalla de
/// juegos, en tres tamaños de teléfono.
const List<Size> tamanos = <Size>[
  Size(360, 640),
  Size(390, 844),
  Size(430, 932),
];

Future<void> comprobarGuias(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  expect(tester.takeException(), isNull);
}

Future<void> irAJuegos(WidgetTester tester) async {
  await tester.tap(
    find.descendant(of: find.byType(LiqNavBar), matching: find.text('Juegos')),
  );
  await tester.pumpAndSettle();
}

/// Plantilla de dos jugadores y un juego programado con asistencia y orden.
Future<(Jugador, Jugador, Juego)> prepararJuego(
  WidgetTester tester,
  BaseDeDatos db,
) async {
  final Jugador ana = await sembrarJugador(
    tester,
    db,
    nombre: 'Ana Ejemplo',
    numero: 7,
  );
  final Jugador beto = await sembrarJugador(tester, db, nombre: 'Beto Ejemplo');
  final Juego juego = await sembrarJuego(
    tester,
    db,
    rival: 'Cuervos',
    asistencia: <String, bool>{ana.id: true, beto.id: true},
    orden: <String>[ana.id, beto.id],
  );
  return (ana, beto, juego);
}

void main() {
  for (final Size tamano in tamanos) {
    final String t = '${tamano.width.toInt()}×${tamano.height.toInt()}';

    testApp('Juegos vacío: áreas táctiles y etiquetas ($t)', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true, tamano: tamano);
      await irAJuegos(tester);

      await comprobarGuias(tester);
      handle.dispose();
    });

    testApp('Juegos con partidos: áreas táctiles y etiquetas ($t)', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        tamano: tamano,
      );
      await prepararJuego(tester, db);
      await irAJuegos(tester);
      await esperarDatos(tester);

      await comprobarGuias(tester);
      handle.dispose();
    });

    testApp('Formulario de juego: áreas táctiles y etiquetas ($t)', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true, tamano: tamano);
      await irAJuegos(tester);
      await tester.tap(find.byKey(const ValueKey<String>('nuevo-juego')));
      await tester.pumpAndSettle();

      await comprobarGuias(tester);
      handle.dispose();
    });

    testApp('Detalle de juego: áreas táctiles y etiquetas ($t)', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        tamano: tamano,
      );
      await prepararJuego(tester, db);
      await irAJuegos(tester);
      await esperarDatos(tester);
      await tester.tap(find.text('vs Cuervos'));
      await tester.pumpAndSettle();

      await comprobarGuias(tester);
      handle.dispose();
    });

    testApp('Asistencia y orden al bat: áreas táctiles y etiquetas ($t)', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        tamano: tamano,
      );
      await prepararJuego(tester, db);
      await irAJuegos(tester);
      await esperarDatos(tester);
      await tester.tap(find.text('vs Cuervos'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('editar-juego')));
      await tester.pumpAndSettle();

      await tocarConScroll(
        tester,
        find.byKey(const ValueKey<String>('fila-asistencia')),
      );
      await tester.pumpAndSettle();
      await comprobarGuias(tester); // asistencia

      await tester.tap(find.byKey(const ValueKey<String>('asistencia-listo')));
      await tester.pumpAndSettle();
      await tocarConScroll(
        tester,
        find.byKey(const ValueKey<String>('fila-orden')),
      );
      await tester.pumpAndSettle();
      await comprobarGuias(tester); // orden al bat
      handle.dispose();
    });
  }

  testApp('los formularios de juego no se desbordan con texto al 200 %', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final BaseDeDatos db = await abrirApp(
      tester,
      conEquipo: true,
      tamano: const Size(360, 640),
    );
    await prepararJuego(tester, db);
    await irAJuegos(tester);
    await esperarDatos(tester);
    expect(tester.takeException(), isNull); // lista

    await tester.tap(find.text('vs Cuervos'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull); // detalle

    await tester.tap(find.byKey(const ValueKey<String>('editar-juego')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull); // formulario

    await tocarConScroll(
      tester,
      find.byKey(const ValueKey<String>('fila-asistencia')),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull); // asistencia

    await tester.tap(find.byKey(const ValueKey<String>('asistencia-listo')));
    await tester.pumpAndSettle();
    await tocarConScroll(
      tester,
      find.byKey(const ValueKey<String>('fila-orden')),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull); // orden al bat
  });

  testApp(
    'cada fila de la lista de juegos se anuncia con rival, fecha y estado',
    (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db);
      await irAJuegos(tester);
      await esperarDatos(tester);

      final String etiqueta = tester
          .getSemantics(find.widgetWithText(LiqPressable, 'vs Cuervos'))
          .label;
      expect(etiqueta, startsWith('vs Cuervos'));
      expect(etiqueta, endsWith('Programado'));
      handle.dispose();
    },
  );
}
