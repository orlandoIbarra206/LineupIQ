import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/design_system/design_system.dart';

import '../../../support/app_de_pruebas.dart';

const ValueKey<String> abrirAjustes = ValueKey<String>('abrir-ajustes');
const ValueKey<String> cerrarSesion = ValueKey<String>('cerrar-sesion');
const ValueKey<String> filaEquipo = ValueKey<String>('ajustes-equipo');
const ValueKey<String> filaVibracion = ValueKey<String>('ajuste-vibracion');
const ValueKey<String> campoNombreEquipo = ValueKey<String>('nombre-equipo');
const ValueKey<String> botonGuardarEquipo = ValueKey<String>('guardar-equipo');

Future<void> irAAjustes(WidgetTester tester) async {
  await tester.tap(find.byKey(abrirAjustes));
  await tester.pumpAndSettle();
}

/// La fila de la vibración queda más abajo desde que hay sección de Seguridad.
Future<void> verVibracion(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(filaVibracion));
  await tester.pumpAndSettle();
}

Future<List<EquipoFila>> equiposEnBase(
  WidgetTester tester,
  BaseDeDatos db,
) async => (await tester.runAsync(() => db.select(db.equipos).get()))!;

Future<Map<String, String>> preferenciasEnBase(
  WidgetTester tester,
  BaseDeDatos db,
) async {
  final List<PreferenciaFila> filas = (await tester.runAsync(
    () => db.select(db.preferencias).get(),
  ))!;
  return <String, String>{
    for (final PreferenciaFila f in filas) f.clave: f.valor,
  };
}

void main() {
  group('abrir Ajustes', () {
    testApp(
      'Inicio tiene un engrane que abre Ajustes y se vuelve con la flecha',
      (tester) async {
        await abrirApp(tester, conEquipo: true);

        await irAAjustes(tester);

        expect(find.text('Ajustes'), findsOneWidget);
        expect(find.byType(LiqNavBar), findsNothing); // pantalla completa
        await tester.tap(find.bySemanticsLabel('Volver'));
        await tester.pumpAndSettle();
        expect(find.text('Aquí verás tu próximo juego'), findsOneWidget);
        expect(find.byType(LiqNavBar), findsOneWidget);
      },
    );

    testApp(
      'muestra la sesión, el equipo, la vibración y a dónde van los datos',
      (tester) async {
        await abrirApp(tester, conEquipo: true);
        await irAAjustes(tester);

        expect(find.text(usuarioDePrueba), findsOneWidget);
        expect(find.textContaining('La app se bloquea sola'), findsOneWidget);
        expect(find.text('Equipo Ejemplo'), findsOneWidget);
        expect(find.text('Slowpitch'), findsOneWidget);
        // Seguridad: bloqueo automático (5 minutos por omisión) y la entrada a
        // la contraseña y el código.
        expect(find.text('Bloqueo automático'), findsOneWidget);
        expect(find.text('5 min'), findsOneWidget);
        expect(
          find.text('Contraseña y código de recuperación'),
          findsOneWidget,
        );
        await tester.ensureVisible(find.byKey(filaVibracion));
        await tester.pumpAndSettle();
        expect(find.text('Vibración al anotar'), findsOneWidget);
        expect(
          find.textContaining('únicamente cuando tú compartes'),
          findsOneWidget,
        );
        // Lo que la contraseña protege: ahora también cifra la base de datos.
        expect(find.textContaining('Tus datos están cifrados'), findsOneWidget);
        expect(
          find.textContaining('los datos se copian solos'),
          findsOneWidget,
        );
      },
    );
  });

  group('bloqueo automático', () {
    final Finder uno = find.descendant(
      of: find.byKey(const ValueKey<String>('ajustes-bloqueo')),
      matching: find.text('1 min'),
    );

    testApp('se elige cuánto puede estar la app fuera y se recuerda', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await irAAjustes(tester);
      await tester.ensureVisible(uno);
      await tester.pumpAndSettle();

      await tester.tap(uno);
      await esperarDatos(tester);
      expect(
        (await preferenciasEnBase(tester, db))['ajustes.bloqueo_minutos'],
        '1',
      );

      await tester.tap(find.text('Al salir'));
      await esperarDatos(tester);
      expect(
        (await preferenciasEnBase(tester, db))['ajustes.bloqueo_minutos'],
        '0',
      );

      await tester.tap(find.text('15 min'));
      await esperarDatos(tester);
      expect(
        (await preferenciasEnBase(tester, db))['ajustes.bloqueo_minutos'],
        '15',
      );
    });
  });

  group('cerrar sesión', () {
    testApp('pide confirmación: cancelar deja la sesión abierta', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await irAAjustes(tester);

      await tester.tap(find.byKey(cerrarSesion));
      await tester.pumpAndSettle();
      expect(find.text('¿Cerrar la sesión?'), findsOneWidget);
      expect(
        find.textContaining('Para volver a entrar necesitarás tu contraseña'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancelar'));
      await esperarDatos(tester);

      expect(find.text('Ajustes'), findsOneWidget);
      expect(find.text('Hola, $usuarioDePrueba'), findsNothing);
      expect(await preferenciasEnBase(tester, db), isNotEmpty);
    });

    testApp('confirmar bloquea la app, pide la contraseña y no borra nada', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarJugador(tester, db, nombre: 'Ana Ejemplo');
      await irAAjustes(tester);

      await tester.tap(find.byKey(cerrarSesion));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sí, cerrar sesión'));
      await esperarDatos(tester);

      expect(find.text('Hola, $usuarioDePrueba'), findsOneWidget);
      expect(find.byType(LiqNavBar), findsNothing);
      // La cuenta, el equipo y sus jugadores siguen en el teléfono.
      expect(
        (await preferenciasEnBase(tester, db)).keys,
        contains('cuenta.usuario'),
      );
      expect(await equiposEnBase(tester, db), hasLength(1));
      expect(
        (await tester.runAsync(() => db.select(db.jugadores).get()))!,
        hasLength(1),
      );

      // Sin la contraseña no se entra; con ella, todo está donde se dejó.
      await tester.enterText(
        find.byKey(const ValueKey<String>('contrasena-bloqueo')),
        'otra-clave-cualquiera',
      );
      await tester.tap(find.byKey(const ValueKey<String>('entrar')));
      await esperarDatos(tester);
      expect(find.byType(LiqNavBar), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey<String>('contrasena-bloqueo')),
        contrasenaDePrueba,
      );
      await tester.tap(find.byKey(const ValueKey<String>('entrar')));
      await esperarDatos(tester);
      // Vuelve a Ajustes, donde estaba, con todo en su lugar.
      expect(find.text('Ajustes'), findsOneWidget);
      expect(find.text('Hola, $usuarioDePrueba'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LiqNavBar), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(LiqNavBar),
          matching: find.text('Equipo'),
        ),
      );
      await esperarDatos(tester);
      expect(find.text('Ana Ejemplo'), findsOneWidget);
    });
  });

  group('editar el equipo', () {
    testApp('cambia el nombre y la modalidad, y vuelve a Ajustes', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await irAAjustes(tester);

      await tester.tap(find.byKey(filaEquipo));
      await tester.pumpAndSettle();
      expect(find.text('Editar equipo'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(campoNombreEquipo),
          matching: find.text('Equipo Ejemplo'),
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('Los juegos que ya programaste conservan la suya'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(campoNombreEquipo),
        '  Cuervos de Ejemplo ',
      );
      await tester.tap(find.text('Fastpitch'));
      await tester.pump();
      await tester.tap(find.byKey(botonGuardarEquipo));
      await esperarDatos(tester);

      // De vuelta en Ajustes, con lo nuevo.
      expect(find.text('Editar equipo'), findsNothing);
      expect(find.text('Cuervos de Ejemplo'), findsOneWidget);
      expect(find.text('Fastpitch'), findsOneWidget);
      final List<EquipoFila> equipos = await equiposEnBase(tester, db);
      expect(equipos.single.nombre, 'Cuervos de Ejemplo'); // sin espacios
      expect(equipos.single.tipoJuego, 'FASTPITCH');
    });

    testApp('un nombre vacío o largo muestra el error y no guarda', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await irAAjustes(tester);
      await tester.tap(find.byKey(filaEquipo));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(campoNombreEquipo), '   ');
      await tester.tap(find.byKey(botonGuardarEquipo));
      await tester.pumpAndSettle();
      expect(find.text('Escribe el nombre del equipo.'), findsOneWidget);

      await tester.enterText(find.byKey(campoNombreEquipo), 'x' * 81);
      await tester.pump();
      expect(
        find.text('El nombre puede tener hasta 80 caracteres.'),
        findsOneWidget,
      );

      expect(find.text('Editar equipo'), findsOneWidget);
      expect((await equiposEnBase(tester, db)).single.nombre, 'Equipo Ejemplo');
    });

    testApp('la flecha vuelve sin guardar los cambios', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await irAAjustes(tester);
      await tester.tap(find.byKey(filaEquipo));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(campoNombreEquipo), 'Otro nombre');
      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();

      expect(find.text('Ajustes'), findsOneWidget);
      expect((await equiposEnBase(tester, db)).single.nombre, 'Equipo Ejemplo');
    });

    testApp('la fila del equipo se anuncia con su nombre y modalidad', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true);
      await irAAjustes(tester);

      expect(
        find.bySemanticsLabel('Editar equipo: Equipo Ejemplo, Slowpitch'),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('vibración al anotar', () {
    testApp('empieza encendida y se anuncia como interruptor', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true);
      await irAAjustes(tester);
      await verVibracion(tester);

      final SemanticsData datos = tester
          .getSemantics(find.byKey(filaVibracion))
          .getSemanticsData();
      expect(datos.flagsCollection.isToggled, Tristate.isTrue);
      expect(datos.flagsCollection.isButton, isFalse);
      expect(datos.label, startsWith('Vibración al anotar'));
      expect(tester.widget<LiqHaptica>(find.byType(LiqHaptica)).activa, isTrue);
      handle.dispose();
    });

    testApp('apagarla se guarda y la app deja de vibrar', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await irAAjustes(tester);
      await verVibracion(tester);

      await tester.tap(find.byKey(filaVibracion));
      await esperarDatos(tester);

      expect(
        (await preferenciasEnBase(tester, db))['ajustes.vibracion'],
        'false',
      );
      expect(
        tester
            .getSemantics(find.byKey(filaVibracion))
            .getSemanticsData()
            .flagsCollection
            .isToggled,
        Tristate.isFalse,
      );
      expect(
        tester.widget<LiqHaptica>(find.byType(LiqHaptica)).activa,
        isFalse,
      );

      // Y se puede volver a encender.
      await tester.tap(find.byKey(filaVibracion));
      await esperarDatos(tester);
      expect(
        (await preferenciasEnBase(tester, db))['ajustes.vibracion'],
        'true',
      );
      expect(tester.widget<LiqHaptica>(find.byType(LiqHaptica)).activa, isTrue);
      handle.dispose();
    });

    testApp('una vibración apagada se recuerda al volver a abrir la app', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);
      await irAAjustes(tester);
      await verVibracion(tester);
      await tester.tap(find.byKey(filaVibracion));
      await esperarDatos(tester);
      expect(
        tester.widget<LiqHaptica>(find.byType(LiqHaptica)).activa,
        isFalse,
      );

      // Se cierra Ajustes (con la flecha del sistema, porque la de la pantalla
      // quedó desplazada) y se vuelve a entrar: la lee de la base.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await irAAjustes(tester);
      expect(
        tester.widget<LiqHaptica>(find.byType(LiqHaptica)).activa,
        isFalse,
      );
    });
  });

  group('accesibilidad de Ajustes', () {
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

    for (final Size tamano in tamanos) {
      final String t = '${tamano.width.toInt()}×${tamano.height.toInt()}';

      testApp('Ajustes: áreas táctiles y etiquetas ($t)', (tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await abrirApp(tester, conEquipo: true, tamano: tamano);
        await irAAjustes(tester);

        await comprobarGuias(tester);
        handle.dispose();
      });

      testApp('Editar equipo: áreas táctiles y etiquetas ($t)', (tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await abrirApp(tester, conEquipo: true, tamano: tamano);
        await irAAjustes(tester);
        await tester.tap(find.byKey(filaEquipo));
        await tester.pumpAndSettle();

        await comprobarGuias(tester);
        handle.dispose();
      });
    }

    testApp('Inicio con el engrane: áreas táctiles y etiqueta', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true);

      expect(find.bySemanticsLabel('Ajustes'), findsOneWidget);
      await comprobarGuias(tester);
      handle.dispose();
    });

    testApp('nada se desborda con texto al 200 %', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await abrirApp(tester, conEquipo: true, tamano: const Size(360, 640));
      await irAAjustes(tester);
      expect(tester.takeException(), isNull);

      // Con texto tan grande la fila queda más abajo: la lista se desplaza.
      await tester.ensureVisible(find.byKey(filaEquipo));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(filaEquipo));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(campoNombreEquipo), '');
      await tester.tap(find.byKey(botonGuardarEquipo));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
