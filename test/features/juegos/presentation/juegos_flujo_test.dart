import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/design_system/design_system.dart';
import 'package:lineupiq/features/juegos/presentation/juegos_providers.dart';

import '../../../support/app_de_pruebas.dart';

const ValueKey<String> nuevoJuego = ValueKey<String>('nuevo-juego');
const ValueKey<String> campoRival = ValueKey<String>('rival-juego');
const ValueKey<String> campoEntradas = ValueKey<String>('entradas-juego');
const ValueKey<String> campoBateadores = ValueKey<String>('bateadores-juego');
const ValueKey<String> filaAsistencia = ValueKey<String>('fila-asistencia');
const ValueKey<String> filaOrden = ValueKey<String>('fila-orden');
const ValueKey<String> guardarJuego = ValueKey<String>('guardar-juego');
const ValueKey<String> editarJuego = ValueKey<String>('editar-juego');
const ValueKey<String> cancelarJuego = ValueKey<String>('cancelar-juego');

Future<void> irAJuegos(WidgetTester tester) async {
  await tester.tap(
    find.descendant(of: find.byType(LiqNavBar), matching: find.text('Juegos')),
  );
  await tester.pumpAndSettle();
}

Future<List<JuegoFila>> juegosEnBase(
  WidgetTester tester,
  BaseDeDatos db,
) async => (await tester.runAsync(() => db.select(db.juegos).get()))!;

/// Abre el formulario de un juego nuevo desde la pestaña Juegos.
Future<void> abrirFormularioNuevo(WidgetTester tester) async {
  await irAJuegos(tester);
  await tester.tap(find.byKey(nuevoJuego));
  await tester.pumpAndSettle();
}

/// Plantilla de ejemplo: Ana y Beto.
Future<(Jugador, Jugador)> sembrarPlantilla(
  WidgetTester tester,
  BaseDeDatos db,
) async => (
  await sembrarJugador(tester, db, nombre: 'Ana Ejemplo', numero: 7),
  await sembrarJugador(
    tester,
    db,
    nombre: 'Beto Ejemplo',
    posicion: Posicion.catcher,
  ),
);

void main() {
  group('ordenarParaLista', () {
    Juego juego(String id, EstadoJuego estado, DateTime fecha) => Juego(
      id: id,
      equipoId: 'e',
      categoria: CategoriaJuego.temporada,
      tipoJuego: TipoJuego.slowpitch,
      rival: id,
      fechaHora: fecha,
      estado: estado,
      somosLocales: true,
      entradasProgramadas: 7,
      bateadoresEnOrden: 9,
    );

    test('programados primero (el más próximo arriba) y luego el resto, del más reciente', () {
      final List<Juego> orden = ordenarParaLista(<Juego>[
        juego('terminado-viejo', EstadoJuego.finalizado, DateTime.utc(2026, 3)),
        juego(
          'programado-lejano',
          EstadoJuego.programado,
          DateTime.utc(2026, 9),
        ),
        juego('cancelado', EstadoJuego.cancelado, DateTime.utc(2026, 5)),
        juego(
          'programado-cercano',
          EstadoJuego.programado,
          DateTime.utc(2026, 7),
        ),
        juego(
          'terminado-reciente',
          EstadoJuego.finalizado,
          DateTime.utc(2026, 6),
        ),
      ]);
      expect(orden.map((Juego j) => j.rival), <String>[
        'programado-cercano',
        'programado-lejano',
        'terminado-reciente',
        'cancelado',
        'terminado-viejo',
      ]);
    });
  });

  group('lista de juegos', () {
    testApp('sin juegos ofrece programar el primero', (tester) async {
      await abrirApp(tester, conEquipo: true);
      await irAJuegos(tester);

      expect(find.text('Todavía no hay juegos'), findsOneWidget);
      expect(find.byKey(nuevoJuego), findsOneWidget);
      // Sin juegos no hay nada que filtrar.
      expect(find.byType(LiqSegmentedControl), findsNothing);
    });

    testApp('filtra por Temporada y Amistosos', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarJuego(tester, db, rival: 'Cuervos');
      await sembrarJuego(
        tester,
        db,
        rival: 'Tigres',
        categoria: CategoriaJuego.amistoso,
      );
      await irAJuegos(tester);
      await esperarDatos(tester);

      expect(find.text('vs Cuervos'), findsOneWidget);
      expect(find.text('vs Tigres'), findsNothing);

      await tester.tap(find.text('Amistosos'));
      await tester.pumpAndSettle();
      expect(find.text('vs Tigres'), findsOneWidget);
      expect(find.text('vs Cuervos'), findsNothing);
    });

    testApp('una categoría sin juegos lo explica y deja programar', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarJuego(tester, db, rival: 'Cuervos');
      await irAJuegos(tester);
      await esperarDatos(tester);

      await tester.tap(find.text('Amistosos'));
      await tester.pumpAndSettle();

      expect(find.text('No hay juegos en esta categoría'), findsOneWidget);
      expect(find.byKey(nuevoJuego), findsOneWidget);
    });

    testApp('cada juego muestra su rival, fecha y estado', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarJuego(tester, db, rival: 'Cuervos');
      await irAJuegos(tester);
      await esperarDatos(tester);

      expect(find.text('vs Cuervos'), findsOneWidget);
      expect(find.text('Programado'), findsOneWidget);
    });
  });

  group('programar un juego', () {
    testApp('crea el juego con toda la plantilla presente', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final (Jugador ana, Jugador beto) = await sembrarPlantilla(tester, db);
      await abrirFormularioNuevo(tester);

      expect(find.text('Nuevo juego'), findsWidgets);
      expect(find.text('Configura el próximo encuentro'), findsOneWidget);
      expect(find.byType(LiqNavBar), findsNothing); // pantalla completa

      await tester.enterText(find.byKey(campoRival), '  Cuervos Ejemplo ');
      await tocarConScroll(tester, find.byKey(guardarJuego));
      await esperarDatos(tester);

      // De vuelta en la lista, con el juego programado.
      expect(find.text('vs Cuervos Ejemplo'), findsOneWidget);
      expect(find.text('Programado'), findsOneWidget);

      final List<JuegoFila> juegos = await juegosEnBase(tester, db);
      expect(juegos, hasLength(1));
      expect(juegos.single.rival, 'Cuervos Ejemplo'); // sin espacios sobrantes
      expect(juegos.single.estado, 'PROGRAMADO');
      expect(juegos.single.categoria, 'TEMPORADA');
      expect(juegos.single.tipoJuego, 'SLOWPITCH'); // la del equipo
      expect(juegos.single.somosLocales, isTrue);
      expect(juegos.single.entradasProgramadas, 7);
      expect(juegos.single.bateadoresEnOrden, 10);
      expect(juegos.single.temporadaId, isNotNull);

      final List<TemporadaFila> temporadas = (await tester.runAsync(
        () => db.select(db.temporadas).get(),
      ))!;
      expect(temporadas.single.nombre, 'Temporada ${DateTime.now().year}');
      expect(temporadas.single.activa, isTrue);

      final List<AsistenciaFila> asistencia = (await tester.runAsync(
        () => db.select(db.asistencias).get(),
      ))!;
      expect(
        asistencia.map((AsistenciaFila a) => a.jugadorId).toSet(),
        <String>{ana.id, beto.id},
      );
      expect(asistencia.every((AsistenciaFila a) => a.presente), isTrue);
    });

    testApp('un amistoso no usa temporada', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await abrirFormularioNuevo(tester);

      await tester.enterText(find.byKey(campoRival), 'Tigres');
      await tocarConScroll(tester, find.text('Amistoso'));
      await tester.pump();
      await tocarConScroll(tester, find.text('Visitante'));
      await tester.pump();
      await tester.enterText(find.byKey(campoEntradas), '5');
      await tocarConScroll(tester, find.byKey(guardarJuego));
      await esperarDatos(tester);

      final JuegoFila juego = (await juegosEnBase(tester, db)).single;
      expect(juego.categoria, 'AMISTOSO');
      expect(juego.temporadaId, isNull);
      expect(juego.somosLocales, isFalse);
      expect(juego.entradasProgramadas, 5);
      expect(
        await tester.runAsync(() => db.select(db.temporadas).get()),
        isEmpty,
      );
    });

    testApp(
      'sin rival o con reglas fuera de rango muestra errores y no guarda',
      (tester) async {
        final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
        await abrirFormularioNuevo(tester);

        await tester.enterText(find.byKey(campoEntradas), '0');
        await tester.enterText(find.byKey(campoBateadores), '31');
        await tocarConScroll(tester, find.byKey(guardarJuego));
        await tester.pumpAndSettle();

        expect(find.text('Escribe el nombre del rival.'), findsOneWidget);
        expect(find.text('Las entradas deben ser de 1 a 20.'), findsOneWidget);
        expect(
          find.text('Los bateadores deben ser de 1 a 30.'),
          findsOneWidget,
        );
        expect(await juegosEnBase(tester, db), isEmpty);
      },
    );

    testApp('los selectores de fecha y hora se abren y se pueden aceptar', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);
      await abrirFormularioNuevo(tester);

      await tester.tap(find.byKey(const ValueKey<String>('fecha-juego')));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('ACEPTAR'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('hora-juego')));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.text('ACEPTAR'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsNothing);
    });
  });

  group('foco y teclado', () {
    testApp(
      'al volver de un selector o de otra pantalla no reaparece el teclado',
      (tester) async {
        final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
        await sembrarPlantilla(tester, db);
        await abrirFormularioNuevo(tester);
        // Al abrir, el campo Rival tiene el foco y el teclado.
        expect(tester.testTextInput.isVisible, isTrue);

        // Selector de fecha.
        await tester.tap(find.byKey(const ValueKey<String>('fecha-juego')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('ACEPTAR'));
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isFalse);

        // Pantalla de asistencia.
        await tocarConScroll(tester, find.byKey(filaAsistencia));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('asistencia-listo')),
        );
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isFalse);
      },
    );
  });

  group('asistencia', () {
    testApp('muestra a todos presentes y deja quitar y volver a marcar', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final (Jugador ana, Jugador beto) = await sembrarPlantilla(tester, db);
      await abrirFormularioNuevo(tester);
      await tester.enterText(find.byKey(campoRival), 'Cuervos');

      await tocarConScroll(tester, find.byKey(filaAsistencia));
      await tester.pumpAndSettle();
      expect(find.text('2 de 2 presentes'), findsOneWidget);

      await tester.tap(find.byKey(ValueKey<String>('asiste-${beto.id}')));
      await tester.pumpAndSettle();
      expect(find.text('1 de 2 presentes'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('marcar-todos')));
      await tester.pumpAndSettle();
      expect(find.text('2 de 2 presentes'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('marcar-todos')));
      await tester.pumpAndSettle();
      expect(find.text('0 de 2 presentes'), findsOneWidget);

      await tester.tap(find.byKey(ValueKey<String>('asiste-${ana.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('asistencia-listo')));
      await tester.pumpAndSettle();

      // El formulario recibe el resultado y lo guarda.
      expect(find.text('1 de 2 presentes'), findsOneWidget);
      await tocarConScroll(tester, find.byKey(guardarJuego));
      await esperarDatos(tester);

      final Map<String, bool> guardada = {
        for (final AsistenciaFila a in (await tester.runAsync(
          () => db.select(db.asistencias).get(),
        ))!)
          a.jugadorId: a.presente,
      };
      expect(guardada, <String, bool>{ana.id: true, beto.id: false});
    });

    testApp('la flecha de regreso descarta los cambios', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarPlantilla(tester, db);
      await abrirFormularioNuevo(tester);

      await tocarConScroll(tester, find.byKey(filaAsistencia));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('marcar-todos')));
      await tester.pumpAndSettle();
      expect(find.text('0 de 2 presentes'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(find.text('2 de 2 presentes'), findsOneWidget); // sin cambios
    });

    testApp('sin jugadores lo explica', (tester) async {
      await abrirApp(tester, conEquipo: true);
      await abrirFormularioNuevo(tester);
      await tocarConScroll(tester, find.byKey(filaAsistencia));
      await tester.pumpAndSettle();

      expect(
        find.text('Todavía no hay jugadores. Agrégalos en la pestaña Equipo.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('marcar-todos')), findsNothing);
    });
  });

  group('orden al bat', () {
    Future<void> abrirOrden(WidgetTester tester) async {
      await tocarConScroll(tester, find.byKey(filaOrden));
      await tester.pumpAndSettle();
    }

    testApp('agrega a todos, reordena arrastrando y guarda el orden', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final (Jugador ana, Jugador beto) = await sembrarPlantilla(tester, db);
      await abrirFormularioNuevo(tester);
      await tester.enterText(find.byKey(campoRival), 'Cuervos');
      await abrirOrden(tester);

      expect(find.text('EN EL ORDEN (0/10)'), findsOneWidget);
      expect(find.text('Aún no hay bateadores en el orden.'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('agregar-a-todos')));
      await tester.pumpAndSettle();
      expect(find.text('EN EL ORDEN (2/10)'), findsOneWidget);
      expect(
        find.text('No hay más jugadores presentes para agregar.'),
        findsOneWidget,
      );

      double y(String nombre) => tester
          .getTopLeft(
            find.descendant(
              of: find.byType(ReorderableListView),
              matching: find.text(nombre),
            ),
          )
          .dy;
      expect(
        y('Ana Ejemplo'),
        lessThan(y('Beto Ejemplo')),
      ); // 1.º Ana, 2.º Beto

      // Arrastra el asa de Ana hacia abajo, por debajo de Beto.
      final TestGesture gesto = await tester.startGesture(
        tester.getCenter(find.byIcon(Icons.drag_handle).first),
      );
      await gesto.moveBy(const Offset(0, 24));
      await tester.pump();
      await gesto.moveBy(const Offset(0, 120));
      await tester.pump();
      await gesto.up();
      await tester.pumpAndSettle();
      expect(y('Beto Ejemplo'), lessThan(y('Ana Ejemplo'))); // ahora Beto 1.º

      await tester.tap(find.byKey(const ValueKey<String>('orden-listo')));
      await tester.pumpAndSettle();
      expect(find.text('2 bateadores'), findsOneWidget);

      await tocarConScroll(tester, find.byKey(guardarJuego));
      await esperarDatos(tester);

      final List<AlineacionJugadorFila> filas = (await tester.runAsync(
        () =>
            (db.select(db.alineacionJugadores)..orderBy([
                  (AlineacionJugadores t) => OrderingTerm.asc(t.orden),
                ]))
                .get(),
      ))!;
      expect(filas.map((AlineacionJugadorFila f) => f.jugadorId), <String>[
        beto.id,
        ana.id,
      ]);
    });

    testApp('agregar y quitar bateadores uno por uno', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final (Jugador ana, _) = await sembrarPlantilla(tester, db);
      await abrirFormularioNuevo(tester);
      await abrirOrden(tester);

      await tester.tap(find.byKey(ValueKey<String>('disponible-${ana.id}')));
      await tester.pumpAndSettle();
      expect(find.text('EN EL ORDEN (1/10)'), findsOneWidget);
      expect(
        find.byKey(ValueKey<String>('disponible-${ana.id}')),
        findsNothing,
      );

      await tester.tap(find.bySemanticsLabel(RegExp('Quitar del orden')).first);
      await tester.pumpAndSettle();
      expect(find.text('EN EL ORDEN (0/10)'), findsOneWidget);
      expect(
        find.byKey(ValueKey<String>('disponible-${ana.id}')),
        findsOneWidget,
      );
    });

    testApp('respeta el máximo de bateadores del juego', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final (Jugador ana, Jugador beto) = await sembrarPlantilla(tester, db);
      await abrirFormularioNuevo(tester);
      await tester.enterText(find.byKey(campoBateadores), '1');
      await abrirOrden(tester);
      expect(find.text('EN EL ORDEN (0/1)'), findsOneWidget);

      await tester.tap(find.byKey(ValueKey<String>('disponible-${ana.id}')));
      await tester.pumpAndSettle();

      expect(
        find.text('El orden ya tiene el máximo de 1 bateadores.'),
        findsOneWidget,
      );
      // Beto ya no se puede agregar: la fila está deshabilitada.
      await tester.tap(
        find.byKey(ValueKey<String>('disponible-${beto.id}')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.text('EN EL ORDEN (1/1)'), findsOneWidget);
    });

    testApp('quitar a alguien de la asistencia lo saca del orden', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final (Jugador ana, _) = await sembrarPlantilla(tester, db);
      await abrirFormularioNuevo(tester);
      await tester.enterText(find.byKey(campoRival), 'Cuervos');
      await abrirOrden(tester);
      await tester.tap(find.byKey(const ValueKey<String>('agregar-a-todos')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('orden-listo')));
      await tester.pumpAndSettle();
      expect(find.text('2 bateadores'), findsOneWidget);

      await tocarConScroll(tester, find.byKey(filaAsistencia));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey<String>('asiste-${ana.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('asistencia-listo')));
      await tester.pumpAndSettle();

      expect(find.text('1 bateador'), findsOneWidget);
    });

    testApp('sin presentes explica qué hacer primero', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarPlantilla(tester, db);
      await abrirFormularioNuevo(tester);
      await tocarConScroll(tester, find.byKey(filaAsistencia));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('marcar-todos')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('asistencia-listo')));
      await tester.pumpAndSettle();

      await abrirOrden(tester);

      expect(
        find.text('Primero marca quiénes juegan en el roster disponible.'),
        findsOneWidget,
      );
    });
  });

  group('detalle, edición y cancelación', () {
    Future<void> abrirDetalle(WidgetTester tester, String rival) async {
      await irAJuegos(tester);
      await esperarDatos(tester);
      await tester.tap(find.text('vs $rival'));
      await tester.pumpAndSettle();
    }

    testApp('el detalle muestra los datos, la asistencia y el orden', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final (Jugador ana, Jugador beto) = await sembrarPlantilla(tester, db);
      await sembrarJuego(
        tester,
        db,
        rival: 'Cuervos',
        asistencia: <String, bool>{ana.id: true, beto.id: false},
        orden: <String>[ana.id],
      );
      await abrirDetalle(tester, 'Cuervos');

      expect(find.text('vs Cuervos'), findsWidgets);
      expect(find.text('Programado'), findsOneWidget);
      expect(find.text('Slowpitch'), findsOneWidget);
      expect(find.text('1 de 2 presentes'), findsOneWidget);
      expect(find.text('Ana Ejemplo · Shortstop'), findsOneWidget);
      expect(find.byKey(editarJuego), findsOneWidget);
      expect(find.byKey(cancelarJuego), findsOneWidget);
    });

    testApp('editar cambia los datos y se refleja en el detalle y la lista', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarJuego(tester, db, rival: 'Cuervos');
      await abrirDetalle(tester, 'Cuervos');

      await tester.tap(find.byKey(editarJuego));
      await tester.pumpAndSettle();
      expect(find.text('Editar juego'), findsWidgets);
      expect(find.text('Cuervos'), findsOneWidget); // en el campo

      await tester.enterText(find.byKey(campoRival), 'Tigres');
      await tocarConScroll(tester, find.byKey(guardarJuego));
      await esperarDatos(tester);

      // De vuelta en el detalle, ya con el rival nuevo.
      expect(find.text('vs Tigres'), findsWidgets);
      expect(find.text('vs Cuervos'), findsNothing);
      expect((await juegosEnBase(tester, db)).single.rival, 'Tigres');
    });

    testApp('cancelar pide confirmación: mantener deja el juego como estaba', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarJuego(tester, db, rival: 'Cuervos');
      await abrirDetalle(tester, 'Cuervos');

      await tester.tap(find.byKey(cancelarJuego));
      await tester.pumpAndSettle();
      expect(find.text('¿Cancelar el juego contra Cuervos?'), findsOneWidget);

      await tester.tap(find.text('Mantener juego'));
      await tester.pumpAndSettle();

      expect(find.text('¿Cancelar el juego contra Cuervos?'), findsNothing);
      expect(find.byKey(cancelarJuego), findsOneWidget);
      expect((await juegosEnBase(tester, db)).single.estado, 'PROGRAMADO');
    });

    testApp(
      'al confirmar queda cancelado, sin acciones y visible en la lista',
      (tester) async {
        final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
        await sembrarJuego(tester, db, rival: 'Cuervos');
        await abrirDetalle(tester, 'Cuervos');

        await tester.tap(find.byKey(cancelarJuego));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sí, cancelar juego'));
        await esperarDatos(tester);

        // Vuelve a la lista, donde el juego sigue con su pill de cancelado.
        expect(find.text('vs Cuervos'), findsOneWidget);
        expect(find.text('Cancelado'), findsOneWidget);
        expect((await juegosEnBase(tester, db)).single.estado, 'CANCELADO');

        // El detalle de un juego cancelado no ofrece editar ni cancelar.
        await tester.tap(find.text('vs Cuervos'));
        await tester.pumpAndSettle();
        expect(find.byKey(editarJuego), findsNothing);
        expect(find.byKey(cancelarJuego), findsNothing);
      },
    );
  });
}
