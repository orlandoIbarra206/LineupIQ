import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/design_system/design_system.dart';

import '../../../support/app_de_pruebas.dart';

/// Revisa áreas táctiles (Android 48 dp, iOS 44 dp) y que todo control tenga
/// etiqueta, en tres tamaños de teléfono.
const List<Size> tamanos = <Size>[
  Size(360, 640),
  Size(390, 844),
  Size(430, 932),
];

Future<void> abrirFormularioNuevo(WidgetTester tester) async {
  await tester.tap(
    find.descendant(of: find.byType(LiqNavBar), matching: find.text('Equipo')),
  );
  await tester.pumpAndSettle();
  // Con texto muy grande el estado vacío se desplaza: se llega al botón.
  final Finder agregar = find.byKey(const ValueKey<String>('agregar-jugador'));
  await tester.scrollUntilVisible(
    agregar,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(agregar);
  await tester.pumpAndSettle();
}

Future<void> comprobarGuias(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  expect(tester.takeException(), isNull);
}

void main() {
  for (final Size tamano in tamanos) {
    final String t = '${tamano.width.toInt()}×${tamano.height.toInt()}';

    testApp('Equipo vacío: áreas táctiles y etiquetas ($t)', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true, tamano: tamano);
      await tester.tap(
        find.descendant(
          of: find.byType(LiqNavBar),
          matching: find.text('Equipo'),
        ),
      );
      await tester.pumpAndSettle();

      await comprobarGuias(tester);
      handle.dispose();
    });

    testApp('Equipo con jugadores: áreas táctiles y etiquetas ($t)', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        tamano: tamano,
      );
      await sembrarJugador(tester, db, nombre: 'Ana Ejemplo', numero: 7);
      await sembrarJugador(tester, db, nombre: 'Beto Ejemplo');
      await tester.tap(
        find.descendant(
          of: find.byType(LiqNavBar),
          matching: find.text('Equipo'),
        ),
      );
      await esperarDatos(tester);

      await comprobarGuias(tester);
      handle.dispose();
    });

    testApp('Formulario de jugador: áreas táctiles y etiquetas ($t)', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true, tamano: tamano);
      await abrirFormularioNuevo(tester);

      await comprobarGuias(tester);
      handle.dispose();
    });
  }

  testApp('el formulario no se desborda con texto al 200 %', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await abrirApp(tester, conEquipo: true, tamano: const Size(360, 640));
    await abrirFormularioNuevo(tester);

    // Con errores visibles, que es cuando el formulario ocupa más espacio.
    await tester.tap(find.byKey(const ValueKey<String>('guardar-jugador')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testApp(
    'las pestañas son cinco botones distintos para el lector de pantalla',
    (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true);

      // Cada pestaña es un nodo propio: si se fusionaran, una sola etiqueta
      // contendría varias ("Inicio Juegos Equipo…").
      final Finder pestanas = find.descendant(
        of: find.byType(LiqNavBar),
        matching: find.byType(LiqPressable),
      );
      final List<String> etiquetas = <String>[
        for (int i = 0; i < pestanas.evaluate().length; i++)
          tester.getSemantics(pestanas.at(i)).label,
      ];
      expect(etiquetas, <String>[
        'Inicio',
        'Juegos',
        'Equipo',
        'Stats',
        'Lineup',
      ]);
      handle.dispose();
    },
  );

  testApp('los lectores de pantalla oyen cada campo y el estado de cada chip', (
    tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await abrirApp(tester, conEquipo: true);
    await abrirFormularioNuevo(tester);

    // Cada botón es su propio nodo: la flecha no se fusiona con el título.
    expect(find.bySemanticsLabel('Volver'), findsOneWidget);
    expect(find.bySemanticsLabel('Nuevo jugador'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Nombre')), findsWidgets);
    expect(find.bySemanticsLabel('Posición'), findsOneWidget);

    // Un chip elegido se anuncia como seleccionado.
    await tester.tap(find.text('Catcher'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.widgetWithText(LiqPressable, 'Catcher')),
      matchesSemantics(
        label: 'Catcher',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    handle.dispose();
  });
}
