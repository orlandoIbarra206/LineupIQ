import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/design_system/design_system.dart';

import '../../../support/app_de_pruebas.dart';

const ValueKey<String> campoNombre = ValueKey<String>('nombre-jugador');
const ValueKey<String> campoNumero = ValueKey<String>('numero-jugador');
const ValueKey<String> botonGuardar = ValueKey<String>('guardar-jugador');
const ValueKey<String> botonEliminar = ValueKey<String>('eliminar-jugador');
const ValueKey<String> botonAgregar = ValueKey<String>('agregar-jugador');

/// Toca un elemento que puede estar fuera de la pantalla dentro de una lista.
Future<void> tocar(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(finder);
}

/// Abre el editor de un jugador: su fila lleva al perfil y de ahí a "Editar".
Future<void> abrirEdicion(WidgetTester tester, String nombre) async {
  await tester.tap(find.text(nombre));
  await esperarDatos(tester);
  await tester.tap(find.byKey(const ValueKey<String>('editar-jugador')));
}

Future<void> irAEquipo(WidgetTester tester) async {
  await tester.tap(
    find.descendant(of: find.byType(LiqNavBar), matching: find.text('Equipo')),
  );
  await tester.pumpAndSettle();
}

Future<List<JugadorFila>> jugadoresEnBase(
  WidgetTester tester,
  BaseDeDatos db,
) async => (await tester.runAsync(() => db.select(db.jugadores).get()))!;

void main() {
  group('plantilla', () {
    testApp('sin jugadores la pestaña Equipo ofrece agregar el primero', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);
      await irAEquipo(tester);

      expect(find.text('Tu equipo no tiene jugadores'), findsOneWidget);
      expect(find.text('Sin jugadores'), findsOneWidget);
      expect(find.byKey(botonAgregar), findsOneWidget);
    });

    testApp('muestra a los jugadores por nombre con posición y número', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarJugador(tester, db, nombre: 'Beto', numero: 12);
      await sembrarJugador(
        tester,
        db,
        nombre: 'Ana',
        posicion: Posicion.jardinCentral,
      );
      await irAEquipo(tester);
      await esperarDatos(tester);

      expect(find.text('2 jugadores'), findsOneWidget);
      expect(find.text('Jardín central'), findsOneWidget); // sin número
      expect(find.text('Shortstop · #12'), findsOneWidget);
      final double yAna = tester.getTopLeft(find.text('Ana')).dy;
      final double yBeto = tester.getTopLeft(find.text('Beto')).dy;
      expect(yAna, lessThan(yBeto)); // orden alfabético
    });
  });

  group('alta', () {
    testApp('agrega un jugador y vuelve a la lista', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await irAEquipo(tester);

      await tester.tap(find.byKey(botonAgregar));
      await tester.pumpAndSettle();
      expect(find.text('Nuevo jugador'), findsOneWidget);
      expect(find.byType(LiqNavBar), findsNothing); // pantalla completa

      await tester.enterText(find.byKey(campoNombre), '  Ana Ejemplo ');
      await tester.enterText(find.byKey(campoNumero), '7');
      await tester.tap(find.text('Shortstop'));
      await tester.pump();
      await tester.tap(find.byKey(botonGuardar));
      await esperarDatos(tester);

      // De vuelta en la lista, con el jugador y la barra de pestañas.
      expect(find.text('Nuevo jugador'), findsNothing);
      expect(find.byType(LiqNavBar), findsOneWidget);
      expect(find.text('Ana Ejemplo'), findsOneWidget);
      expect(find.text('Shortstop · #7'), findsOneWidget);
      expect(find.text('1 jugador'), findsOneWidget);

      final List<JugadorFila> filas = await jugadoresEnBase(tester, db);
      expect(filas, hasLength(1));
      expect(filas.single.nombre, 'Ana Ejemplo'); // sin espacios sobrantes
      expect(filas.single.numero, 7);
      expect(filas.single.posicion, 'SS');
    });

    testApp('el número es opcional', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await irAEquipo(tester);
      await tester.tap(find.byKey(botonAgregar));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(campoNombre), 'Luis');
      await tester.tap(find.text('Pitcher'));
      await tester.pump();
      await tester.tap(find.byKey(botonGuardar));
      await esperarDatos(tester);

      expect(find.text('Pitcher'), findsOneWidget);
      expect((await jugadoresEnBase(tester, db)).single.numero, isNull);
    });

    testApp('sin nombre ni posición muestra los errores y no guarda', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await irAEquipo(tester);
      await tester.tap(find.byKey(botonAgregar));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(botonGuardar));
      await tester.pumpAndSettle();

      expect(find.text('Escribe el nombre del jugador.'), findsOneWidget);
      expect(find.text('Elige una posición.'), findsOneWidget);
      expect(
        find.text('Nuevo jugador'),
        findsOneWidget,
      ); // sigue en el formulario
      expect(await jugadoresEnBase(tester, db), isEmpty);
    });

    testApp('el error se quita al corregir el campo', (tester) async {
      await abrirApp(tester, conEquipo: true);
      await irAEquipo(tester);
      await tester.tap(find.byKey(botonAgregar));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(botonGuardar));
      await tester.pumpAndSettle();
      expect(find.text('Escribe el nombre del jugador.'), findsOneWidget);

      await tester.enterText(find.byKey(campoNombre), 'Ana');
      await tester.tap(find.text('Catcher'));
      await tester.pumpAndSettle();

      expect(find.text('Escribe el nombre del jugador.'), findsNothing);
      expect(find.text('Elige una posición.'), findsNothing);
    });

    testApp('un nombre de más de 80 caracteres se rechaza', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await irAEquipo(tester);
      await tester.tap(find.byKey(botonAgregar));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(campoNombre), 'a' * 81);
      await tester.tap(find.text('Catcher'));
      await tester.pump();
      await tester.tap(find.byKey(botonGuardar));
      await tester.pumpAndSettle();

      expect(
        find.text('El nombre puede tener hasta 80 caracteres.'),
        findsOneWidget,
      );
      expect(await jugadoresEnBase(tester, db), isEmpty);
    });

    testApp('el campo de número solo admite hasta tres dígitos', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);
      await irAEquipo(tester);
      await tester.tap(find.byKey(botonAgregar));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(campoNumero), '12ab3456');
      await tester.pump();

      final EditableText campo = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(campoNumero),
          matching: find.byType(EditableText),
        ),
      );
      expect(campo.controller.text, '123');
    });

    testApp('la flecha de regreso vuelve sin guardar', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await irAEquipo(tester);
      await tester.tap(find.byKey(botonAgregar));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(campoNombre), 'Ana');

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(find.text('Nuevo jugador'), findsNothing);
      expect(find.text('Tu equipo no tiene jugadores'), findsOneWidget);
      expect(await jugadoresEnBase(tester, db), isEmpty);
    });
  });

  group('edición y baja', () {
    testApp('abre al jugador con sus datos y guarda los cambios', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarJugador(tester, db, nombre: 'Ana Ejemplo', numero: 7);
      await irAEquipo(tester);
      await esperarDatos(tester);

      await abrirEdicion(tester, 'Ana Ejemplo');
      await tester.pumpAndSettle();
      expect(find.text('Editar jugador'), findsOneWidget);
      expect(find.text('Ana Ejemplo'), findsOneWidget); // en el campo
      expect(find.text('7'), findsOneWidget);

      await tester.enterText(find.byKey(campoNombre), 'Ana Nueva');
      await tester.tap(find.text('Catcher'));
      await tester.pump();
      await tester.tap(find.byKey(botonGuardar));
      await esperarDatos(tester);

      // Al guardar se vuelve al perfil, ya con los datos nuevos.
      expect(find.byKey(botonGuardar), findsNothing);
      expect(find.byKey(const ValueKey<String>('editar-jugador')), findsOne);
      expect(find.text('Ana Nueva'), findsOneWidget);
      expect(find.text('Catcher · #7'), findsOneWidget);
      final JugadorFila fila = (await jugadoresEnBase(tester, db)).single;
      expect(fila.nombre, 'Ana Nueva');
      expect(fila.posicion, 'C');
    });

    testApp('eliminar pide confirmación: cancelar conserva al jugador', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarJugador(tester, db, nombre: 'Ana Ejemplo');
      await irAEquipo(tester);
      await esperarDatos(tester);
      await abrirEdicion(tester, 'Ana Ejemplo');
      await tester.pumpAndSettle();

      await tocar(tester, find.byKey(botonEliminar));
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar a Ana Ejemplo?'), findsOneWidget);
      expect(
        find.textContaining('Los turnos que ya anotaste se conservan'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('¿Eliminar a Ana Ejemplo?'), findsNothing);
      expect(
        find.byKey(botonEliminar),
        findsOneWidget,
      ); // sigue en el formulario
      expect((await jugadoresEnBase(tester, db)).single.eliminadoEn, isNull);
    });

    testApp(
      'al confirmar, el jugador sale de la lista pero la fila se conserva',
      (tester) async {
        final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
        await sembrarJugador(tester, db, nombre: 'Ana Ejemplo');
        await irAEquipo(tester);
        await esperarDatos(tester);
        await abrirEdicion(tester, 'Ana Ejemplo');
        await tester.pumpAndSettle();

        await tocar(tester, find.byKey(botonEliminar));
        await tester.pumpAndSettle();
        await tester.tap(
          find.text('Eliminar'),
        ); // botón del cuadro, no del form
        await esperarDatos(tester);

        expect(find.text('Editar jugador'), findsNothing);
        expect(find.text('Ana Ejemplo'), findsNothing);
        expect(find.text('Tu equipo no tiene jugadores'), findsOneWidget);
        // Borrado lógico: sus turnos futuros no se pierden.
        final JugadorFila fila = (await jugadoresEnBase(tester, db)).single;
        expect(fila.eliminadoEn, isNotNull);
      },
    );

    testApp(
      'si el jugador desaparece mientras se edita, guardar avisa sin cerrar',
      (tester) async {
        final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
        final Jugador ana = await sembrarJugador(tester, db, nombre: 'Ana');
        await irAEquipo(tester);
        await esperarDatos(tester);
        await abrirEdicion(tester, 'Ana');
        await tester.pumpAndSettle();
        // Se elimina por otro lado mientras el formulario está abierto.
        await tester.runAsync(
          () => (db.update(db.jugadores)..where((t) => t.id.equals(ana.id)))
              .write(
                JugadoresCompanion(
                  eliminadoEn: Value(DateTime.now().millisecondsSinceEpoch),
                ),
              ),
        );
        await esperarDatos(tester);
        // La lista detrás ya no la muestra; el formulario sigue abierto con los
        // datos que ya tenía. Guardar ahora falla con un mensaje, sin cerrarse.
        await tester.tap(find.byKey(botonGuardar));
        await esperarDatos(tester);

        expect(
          find.text('No pudimos guardar al jugador. Intenta de nuevo.'),
          findsOneWidget,
        );
        expect(find.text('Editar jugador'), findsOneWidget);
      },
    );
  });
}
