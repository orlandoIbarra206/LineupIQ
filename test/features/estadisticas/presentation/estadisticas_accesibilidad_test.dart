import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/design_system/design_system.dart';

import '../../../support/app_de_pruebas.dart';
import '../../../support/temporada_de_ejemplo.dart';

/// Áreas táctiles (Android 48 dp, iOS 44 dp) y etiquetas de Inicio, Stats,
/// Equipo y el perfil de un jugador, en tres tamaños de teléfono; y texto al
/// 200 % sin desbordes.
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

Future<void> abrirPerfil(WidgetTester tester, String nombre) async {
  await irAPestana(tester, 'Equipo');
  await tester.tap(find.text(nombre));
  await tester.pumpAndSettle();
  await esperarDatos(tester);
}

void main() {
  for (final Size tamano in tamanos) {
    final String t = '${tamano.width.toInt()}×${tamano.height.toInt()}';

    testApp('Inicio con datos: áreas táctiles y etiquetas ($t)', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        tamano: tamano,
      );
      await sembrarTemporada(tester, db);
      await esperarDatos(tester);

      await comprobarGuias(tester);
      handle.dispose();
    });

    testApp('Inicio vacío: áreas táctiles y etiquetas ($t)', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true, tamano: tamano);

      await comprobarGuias(tester);
      handle.dispose();
    });

    testApp('Stats con datos: áreas táctiles y etiquetas ($t)', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        tamano: tamano,
      );
      await sembrarTemporada(tester, db);
      await irAPestana(tester, 'Stats');

      await comprobarGuias(tester);
      handle.dispose();
    });

    testApp('Stats con las dos modalidades: filtros y etiquetas ($t)', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        tamano: tamano,
      );
      final TemporadaDeEjemplo e = await sembrarTemporada(tester, db);
      final Juego rapido = await sembrarJuego(
        tester,
        db,
        rival: 'Rayos',
        tipoJuego: TipoJuego.fastpitch,
        fechaHora: DateTime(2026, 6, 17, 12),
        asistencia: <String, bool>{e.ana.id: true},
        orden: <String>[e.ana.id],
        estado: EstadoJuego.enCurso,
      );
      await sembrarTurnos(tester, db, rapido, <(String, TipoResultado)>[
        (e.ana.id, TipoResultado.sencillo),
      ]);
      await irAPestana(tester, 'Stats');

      await comprobarGuias(tester);
      handle.dispose();
    });

    testApp('Equipo con AVG: áreas táctiles y etiquetas ($t)', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        tamano: tamano,
      );
      await sembrarTemporada(tester, db);
      await irAPestana(tester, 'Equipo');

      await comprobarGuias(tester);
      handle.dispose();
    });

    testApp('Perfil de jugador: áreas táctiles y etiquetas ($t)', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        tamano: tamano,
      );
      await sembrarTemporada(tester, db);
      await abrirPerfil(tester, 'Ana Ejemplo');

      await comprobarGuias(tester);
      handle.dispose();
    });
  }

  testApp('cada fila de la plantilla se lee con su AVG', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
    await sembrarTemporada(tester, db);
    await irAPestana(tester, 'Equipo');

    final String etiqueta = tester
        .getSemantics(find.widgetWithText(LiqPressable, 'Ana Ejemplo'))
        .label;
    expect(etiqueta, 'Ana Ejemplo, Shortstop · #7, AVG .750');
    handle.dispose();
  });

  testApp('las tarjetas de Stats se leen con su nombre completo', (
    tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
    await sembrarTemporada(tester, db);
    await irAPestana(tester, 'Stats');

    expect(find.bySemanticsLabel('Promedio de bateo .250'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Porcentaje de embasado .250'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Porcentaje de slugging .500'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('OPS, embasado más slugging .750'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('AVG por semana, de .125 a .375, en 2 semanas'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testApp('el rival, el líder y el último juego de Inicio se leen completos', (
    tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
    await sembrarTemporada(tester, db);
    await esperarDatos(tester);

    expect(
      find.bySemanticsLabel(
        'Líder de bateo: Ana Ejemplo, AVG .750, 4 turnos al bat',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Récord: 1 ganados, 1 perdidos, 0 empatados'),
      findsOneWidget,
    );
    await mostrar(
      tester,
      find.byKey(const ValueKey<String>('inicio-ultimo-juego')),
    );
    expect(
      find.bySemanticsLabel(
        'Último juego: Tigres, Perdido 0 a 2. Más hits: Ana Ejemplo, 2 de 2',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testApp('Inicio, Stats, Equipo y perfil no se desbordan con texto al 200 %', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final BaseDeDatos db = await abrirApp(
      tester,
      conEquipo: true,
      tamano: const Size(360, 640),
    );
    final TemporadaDeEjemplo e = await sembrarTemporada(tester, db);
    final Juego rapido = await sembrarJuego(
      tester,
      db,
      rival: 'Rayos',
      tipoJuego: TipoJuego.fastpitch,
      fechaHora: DateTime(2026, 6, 17, 12),
      asistencia: <String, bool>{e.ana.id: true},
      orden: <String>[e.ana.id],
      estado: EstadoJuego.enCurso,
    );
    await sembrarTurnos(tester, db, rapido, <(String, TipoResultado)>[
      (e.ana.id, TipoResultado.sencillo),
    ]);
    await esperarDatos(tester);

    Future<void> recorrerLista() async {
      // Baja por la lista hasta el final para construir todo su contenido.
      final Finder lista = find.byType(Scrollable).first;
      for (int i = 0; i < 12; i++) {
        await tester.drag(lista, const Offset(0, -300));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    }

    expect(tester.takeException(), isNull); // Inicio
    await recorrerLista();

    await irAPestana(tester, 'Stats');
    expect(tester.takeException(), isNull);
    await recorrerLista();

    await irAPestana(tester, 'Equipo');
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Ana Ejemplo'));
    await tester.pumpAndSettle();
    await esperarDatos(tester);
    expect(tester.takeException(), isNull); // perfil
    await recorrerLista();
  });
}
