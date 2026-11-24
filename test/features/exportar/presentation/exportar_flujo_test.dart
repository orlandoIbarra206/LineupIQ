import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lineupiq/app/rutas.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/design_system/design_system.dart';

import '../../../support/app_de_pruebas.dart';
import '../../../support/servicios_falsos.dart';
import '../../../support/temporada_de_ejemplo.dart';

const ValueKey<String> botonCompartir = ValueKey<String>('compartir-box-score');

/// Llega a la pantalla de exportar del juego contra [rival] desde la lista de
/// juegos y su detalle, como lo haría una persona.
Future<void> abrirExportarDesdeElDetalle(
  WidgetTester tester,
  String rival,
) async {
  await irAPestana(tester, 'Juegos');
  await mostrar(tester, find.text('vs $rival'));
  await tester.tap(find.text('vs $rival'));
  await tester.pumpAndSettle();
  await esperarDatos(tester);
  await tester.tap(find.byKey(const ValueKey<String>('exportar-box-score')));
  await tester.pumpAndSettle();
  await esperarDatos(tester);
}

void main() {
  group('llegar a Exportar', () {
    testApp('un juego terminado ofrece compartir su box score', (tester) async {
      final ExportacionFalsa falsa = ExportacionFalsa();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        overrides: falsa.overrides,
      );
      await sembrarTemporada(tester, db);

      await abrirExportarDesdeElDetalle(tester, 'Cuervos');

      expect(find.byType(LiqNavBar), findsNothing); // pantalla completa
      expect(find.text('Compartir box score'), findsWidgets);
      expect(find.text('Imagen'), findsOneWidget);
      expect(find.text('PDF'), findsOneWidget);
      expect(find.byKey(botonCompartir), findsOneWidget);
      // La vista previa es la tarjeta que se envía.
      expect(
        find.bySemanticsLabel(RegExp('Vista previa del box score.*Cuervos')),
        findsOneWidget,
      );
      expect(find.text('LINEUPIQ'), findsOneWidget);
      expect(find.text('Hecho con LineupIQ'), findsOneWidget);
    });

    testApp('un juego en curso no tiene botón de compartir en su detalle', (
      tester,
    ) async {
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
      await irAPestana(tester, 'Juegos');
      await tester.tap(find.text('vs Cuervos'));
      await tester.pumpAndSettle();
      await esperarDatos(tester);

      expect(
        find.byKey(const ValueKey<String>('exportar-box-score')),
        findsNothing,
      );
    });

    testApp('abrir Exportar de un juego sin terminar lo explica', (
      tester,
    ) async {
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

      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .push(Rutas.exportar(juego.id));
      await tester.pumpAndSettle();
      await esperarDatos(tester);

      expect(find.text('Este juego todavía no termina'), findsOneWidget);
      expect(find.byKey(botonCompartir), findsNothing);
    });

    testApp('Stats ofrece exportar el box score del último juego terminado', (
      tester,
    ) async {
      final ExportacionFalsa falsa = ExportacionFalsa();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        overrides: falsa.overrides,
      );
      await sembrarTemporada(tester, db);
      await irAPestana(tester, 'Stats');

      final Finder fila = find.byKey(const ValueKey<String>('stats-exportar'));
      await mostrar(tester, fila);
      expect(
        find.descendant(of: fila, matching: find.text('Exportar box score')),
        findsOneWidget,
      );
      // El último juego terminado es el de Tigres.
      expect(
        find.descendant(
          of: fila,
          matching: find.text('Último juego: vs Tigres'),
        ),
        findsOneWidget,
      );

      await tester.tap(fila);
      await tester.pumpAndSettle();
      await esperarDatos(tester);
      expect(find.byKey(botonCompartir), findsOneWidget);
      expect(find.text('TIGRES'), findsWidgets);
    });

    testApp('sin juegos terminados Stats no ofrece exportar', (tester) async {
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
      await sembrarTurnos(tester, db, juego, <(String, TipoResultado)>[
        (ana.id, TipoResultado.sencillo),
      ]);
      await irAPestana(tester, 'Stats');

      expect(
        find.byKey(const ValueKey<String>('stats-exportar')),
        findsNothing,
      );
    });
  });

  group('compartir', () {
    testApp('como imagen entrega el PNG con su nombre y su texto', (
      tester,
    ) async {
      final ExportacionFalsa falsa = ExportacionFalsa();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        overrides: falsa.overrides,
      );
      await sembrarTemporada(tester, db);
      await abrirExportarDesdeElDetalle(tester, 'Cuervos');

      await tester.tap(find.byKey(botonCompartir));
      await esperarDatos(tester);

      expect(falsa.servicio.compartidos, hasLength(1));
      final Compartido c = falsa.servicio.compartidos.single;
      expect(c.nombreArchivo, 'box-score-cuervos-2026-06-03.png');
      expect(c.tipoMime, 'image/png');
      expect(c.bytes, pngFalso);
      // Gana 1 – 0 (el jonrón de Ana); el texto lleva el marcador y el rival.
      expect(c.texto, startsWith('Equipo Ejemplo 1 – 0 Cuervos\n'));
      expect(c.texto, contains('Temporada'));
      expect(c.asunto, 'Equipo Ejemplo 1 – 0 Cuervos');
      // El menú se ancla al botón (lo necesita iPad): el rectángulo que se
      // pasa es el del botón en la pantalla.
      expect(c.origen, tester.getRect(find.byKey(botonCompartir)));
      // Tras compartir, el botón vuelve a estar listo y sin errores.
      expect(find.text('Compartir'), findsOneWidget);
      expect(find.textContaining('No pudimos'), findsNothing);
    });

    testApp('como PDF entrega un PDF válido', (tester) async {
      final ExportacionFalsa falsa = ExportacionFalsa();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        overrides: falsa.overrides,
      );
      await sembrarTemporada(tester, db);
      await abrirExportarDesdeElDetalle(tester, 'Tigres');

      await tester.tap(find.text('PDF'));
      await tester.pumpAndSettle();
      expect(
        find.text('Una hoja tamaño carta para guardar o imprimir.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(botonCompartir));
      await esperarDatos(tester);
      await esperarDatos(tester);

      expect(falsa.servicio.compartidos, hasLength(1));
      final Compartido c = falsa.servicio.compartidos.single;
      expect(c.nombreArchivo, 'box-score-tigres-2026-06-10.pdf');
      expect(c.tipoMime, 'application/pdf');
      expect(latin1.decode(c.bytes.sublist(0, 5)), '%PDF-');
      expect(c.bytes.length, greaterThan(5000));
    });

    testApp('mientras se prepara, el botón lo dice y no se toca de nuevo', (
      tester,
    ) async {
      final ExportacionFalsa falsa = ExportacionFalsa();
      falsa.servicio.espera = Completer<void>();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        overrides: falsa.overrides,
      );
      await sembrarTemporada(tester, db);
      await abrirExportarDesdeElDetalle(tester, 'Cuervos');

      await tester.tap(find.byKey(botonCompartir));
      await tester.pump();
      await esperarDatos(tester);

      expect(find.text('Preparando…'), findsOneWidget);
      expect(
        tester.widget<LiqButton>(find.byKey(botonCompartir)).onPressed,
        isNull,
      );

      falsa.servicio.espera!.complete();
      await esperarDatos(tester);

      expect(find.text('Compartir'), findsOneWidget);
      expect(
        tester.widget<LiqButton>(find.byKey(botonCompartir)).onPressed,
        isNotNull,
      );
      // Un solo archivo, aunque se haya intentado tocar dos veces.
      expect(falsa.servicio.compartidos, hasLength(1));
    });

    testApp('si el menú del sistema falla, avisa y se puede reintentar', (
      tester,
    ) async {
      final ExportacionFalsa falsa = ExportacionFalsa();
      falsa.servicio.falla = true;
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        overrides: falsa.overrides,
      );
      await sembrarTemporada(tester, db);
      await abrirExportarDesdeElDetalle(tester, 'Cuervos');

      await tester.tap(find.byKey(botonCompartir));
      await esperarDatos(tester);
      expect(
        find.text('No pudimos abrir el menú de compartir. Intenta de nuevo.'),
        findsOneWidget,
      );
      expect(falsa.servicio.compartidos, isEmpty);

      falsa.servicio.falla = false;
      await tester.tap(find.byKey(botonCompartir));
      await esperarDatos(tester);
      expect(falsa.servicio.compartidos, hasLength(1));
      expect(find.textContaining('No pudimos'), findsNothing);
    });

    testApp('si no se puede generar la imagen, avisa y no comparte nada', (
      tester,
    ) async {
      final ExportacionFalsa falsa = ExportacionFalsa(capturaFalla: true);
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        overrides: falsa.overrides,
      );
      await sembrarTemporada(tester, db);
      await abrirExportarDesdeElDetalle(tester, 'Cuervos');

      await tester.tap(find.byKey(botonCompartir));
      await esperarDatos(tester);

      expect(
        find.text('No pudimos preparar el archivo. Intenta de nuevo.'),
        findsOneWidget,
      );
      expect(falsa.servicio.compartidos, isEmpty);

      // El PDF no depende de la captura de la imagen: sí se puede compartir.
      await tester.tap(find.text('PDF'));
      await tester.pumpAndSettle();
      expect(find.textContaining('No pudimos'), findsNothing); // se limpió
      await tester.tap(find.byKey(botonCompartir));
      await esperarDatos(tester);
      await esperarDatos(tester);
      expect(falsa.servicio.compartidos, hasLength(1));
      expect(falsa.servicio.compartidos.single.tipoMime, 'application/pdf');
    });
  });

  group('accesibilidad', () {
    const List<Size> tamanos = <Size>[
      Size(360, 640),
      Size(390, 844),
      Size(430, 932),
    ];

    for (final Size tamano in tamanos) {
      final String t = '${tamano.width.toInt()}×${tamano.height.toInt()}';

      testApp('Exportar: áreas táctiles y etiquetas ($t)', (tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        final ExportacionFalsa falsa = ExportacionFalsa();
        final BaseDeDatos db = await abrirApp(
          tester,
          conEquipo: true,
          tamano: tamano,
          overrides: falsa.overrides,
        );
        await sembrarTemporada(tester, db);
        await abrirExportarDesdeElDetalle(tester, 'Cuervos');

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        expect(tester.takeException(), isNull);
        handle.dispose();
      });
    }

    testApp('la vista previa se lee como una imagen con su resumen', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final ExportacionFalsa falsa = ExportacionFalsa();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        overrides: falsa.overrides,
      );
      await sembrarTemporada(tester, db);
      await abrirExportarDesdeElDetalle(tester, 'Tigres');

      // Pierde 0 – 2 contra Tigres.
      expect(
        find.bySemanticsLabel(
          'Vista previa del box score. Equipo Ejemplo 0 – 2 Tigres. '
          'Perdido',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testApp('Exportar no se desborda con texto al 200 %', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final ExportacionFalsa falsa = ExportacionFalsa();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        tamano: const Size(360, 640),
        overrides: falsa.overrides,
      );
      await sembrarTemporada(tester, db);
      await abrirExportarDesdeElDetalle(tester, 'Cuervos');
      expect(tester.takeException(), isNull);

      // El botón fijo de abajo sigue a la vista y se puede tocar.
      await tester.tap(find.byKey(botonCompartir));
      await esperarDatos(tester);
      expect(falsa.servicio.compartidos, hasLength(1));
      expect(tester.takeException(), isNull);
    });
  });
}
