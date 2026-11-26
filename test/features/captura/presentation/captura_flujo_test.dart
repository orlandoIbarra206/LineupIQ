import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/design_system/design_system.dart';

import '../../../support/app_de_pruebas.dart';

/// Ana y Beto, y un juego contra Cuervos con los dos en el orden al bat.
/// El juego es de local: batea en la parte baja y el rival ya bateó en la alta.
Future<(Jugador, Jugador, Juego)> prepararJuego(
  WidgetTester tester,
  BaseDeDatos db, {
  EstadoJuego estado = EstadoJuego.programado,
  bool conOrden = true,
}) async {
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
    orden: conOrden ? <String>[ana.id, beto.id] : const <String>[],
    estado: estado,
  );
  return (ana, beto, juego);
}

/// Una acción de captura recorre varias consultas a la base; en las pruebas
/// cada una necesita que el reloj real avance, así que se espera por rondas.
Future<void> esperarGuardado(WidgetTester tester) async {
  for (int i = 0; i < 4; i++) {
    await esperarDatos(tester);
  }
}

Future<void> irAJuegos(WidgetTester tester) async {
  await tester.tap(
    find.descendant(of: find.byType(LiqNavBar), matching: find.text('Juegos')),
  );
  await tester.pumpAndSettle();
  await esperarGuardado(tester);
}

/// Lista de juegos → detalle del juego contra Cuervos.
Future<void> irAlDetalle(WidgetTester tester) async {
  await irAJuegos(tester);
  await tester.tap(find.text('vs Cuervos'));
  await tester.pumpAndSettle();
  await esperarGuardado(tester);
}

Future<void> tocarClave(WidgetTester tester, String clave) async {
  await tester.tap(find.byKey(ValueKey<String>(clave)));
  await esperarGuardado(tester);
}

/// Abre la hoja de corrección. El botón va dentro de la lista desplazable, así
/// que en una pantalla chica hay que llevarlo a la vista antes de tocarlo.
Future<void> abrirCorreccion(WidgetTester tester) async {
  await tocarConScroll(tester, find.byKey(const ValueKey<String>('corregir')));
  await esperarGuardado(tester);
}

/// Anota un resultado con el botón de la cuadrícula ("1B", "K", "Out"…).
Future<void> anotar(WidgetTester tester, String codigo) async {
  final Finder boton = find.widgetWithText(LiqResultButton, codigo);
  // Con texto muy grande los resultados van dentro de la lista que se
  // desplaza: hay que llevarlos a la vista, como haría la persona.
  if (boton.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      boton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(boton);
  await tester.pumpAndSettle();
  await tester.tap(boton);
  await esperarGuardado(tester);
}

/// Detalle → "Iniciar juego" → captura.
Future<void> iniciarYAbrirCaptura(WidgetTester tester) async {
  await irAlDetalle(tester);
  await tocarClave(tester, 'iniciar-juego');
}

/// Texto dentro del marcador de un equipo ("marcador-nosotros" o "-rival").
Finder cifra(String clave, String valor) => find.descendant(
  of: find.byKey(ValueKey<String>(clave)),
  matching: find.text(valor),
);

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

void main() {
  group('iniciar', () {
    testApp('un juego programado se inicia y abre la captura', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db);
      await iniciarYAbrirCaptura(tester);

      expect(find.text('Entrada 1, baja'), findsOneWidget);
      expect(find.text('Ana Ejemplo'), findsOneWidget);
      expect(find.text('Bateando 1.º · hoy 0-0'), findsOneWidget);
      expect(find.text('Todavía no hay turnos anotados'), findsOneWidget);

      // Al volver, el juego ya está en curso y se continúa desde el detalle.
      await tocarClave(tester, 'volver-captura');
      expect(find.byKey(const ValueKey<String>('continuar-captura')), findsOne);
      expect(find.byKey(const ValueKey<String>('iniciar-juego')), findsNothing);
      expect(find.text('En curso'), findsOneWidget);
    });

    testApp('sin orden al bat explica qué falta y lleva a armarlo', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db, conOrden: false);
      await irAlDetalle(tester);
      await tocarClave(tester, 'iniciar-juego');

      expect(find.text('Falta el orden al bat'), findsOneWidget);
      expect(
        find.text('Arma el orden al bat antes de iniciar el juego.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Armar orden al bat'));
      await tester.pumpAndSettle();
      // Abre el formulario de edición del juego, y el juego sigue programado.
      expect(find.byKey(const ValueKey<String>('fila-orden')), findsOneWidget);
      expect(find.text('Entrada 1, baja'), findsNothing);
    });

    testApp('cancelar el aviso deja el juego programado', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db, conOrden: false);
      await irAlDetalle(tester);
      await tocarClave(tester, 'iniciar-juego');

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('iniciar-juego')), findsOne);
      expect(find.text('Programado'), findsOneWidget);
    });

    testApp('la lista ofrece Iniciar y, en curso, Continuar', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final (_, _, Juego juego) = await prepararJuego(tester, db);
      await irAJuegos(tester);

      final Finder accion = find.byKey(ValueKey<String>('accion-${juego.id}'));
      expect(
        find.descendant(of: accion, matching: find.text('Iniciar')),
        findsOne,
      );

      await tester.tap(accion);
      await esperarGuardado(tester);
      expect(find.text('Entrada 1, baja'), findsOneWidget);

      // De regreso en la lista, el mismo juego ya ofrece Continuar.
      await tocarClave(tester, 'volver-captura');
      expect(
        find.descendant(of: accion, matching: find.text('Continuar')),
        findsOneWidget,
      );
    });

    testApp(
      'Continuar desde la lista abre la captura sin pasar por el detalle',
      (tester) async {
        final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
        final (_, _, Juego juego) = await prepararJuego(
          tester,
          db,
          estado: EstadoJuego.enCurso,
        );
        await irAJuegos(tester);

        final Finder accion = find.byKey(
          ValueKey<String>('accion-${juego.id}'),
        );
        expect(
          find.descendant(of: accion, matching: find.text('Continuar')),
          findsOneWidget,
        );
        await tester.tap(accion);
        await esperarGuardado(tester);
        expect(find.text('Entrada 1, baja'), findsOneWidget);
      },
    );
  });

  group('captura en vivo', () {
    testApp('un sencillo pasa al siguiente bateador y deja un corredor', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db);
      await iniciarYAbrirCaptura(tester);

      await anotar(tester, '1B');

      expect(find.text('Último turno: Sencillo de Ana Ejemplo'), findsOne);
      expect(find.text('Beto Ejemplo'), findsOneWidget);
      expect(find.text('Bateando 2.º · hoy 0-0'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Corredores: Ana Ejemplo en 1.ª'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testApp('deshacer quita el último turno y está apagado sin turnos', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db);
      await iniciarYAbrirCaptura(tester);

      LiqButton deshacer() => tester.widget<LiqButton>(
        find.byKey(const ValueKey<String>('deshacer')),
      );
      expect(deshacer().onPressed, isNull);

      await anotar(tester, '1B');
      expect(deshacer().onPressed, isNotNull);

      await tocarClave(tester, 'deshacer');
      expect(find.text('Todavía no hay turnos anotados'), findsOneWidget);
      expect(find.text('Ana Ejemplo'), findsOneWidget);
      expect(deshacer().onPressed, isNull);
    });

    testApp('tres outs cierran la media entrada', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db);
      await iniciarYAbrirCaptura(tester);

      await anotar(tester, 'Out');
      await anotar(tester, 'K');
      expect(find.text('Entrada 1, baja'), findsOneWidget);
      await anotar(tester, 'Out');

      expect(find.text('Entrada 2, baja'), findsOneWidget);
    });

    testApp('un jonrón suma la carrera al marcador', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db);
      await iniciarYAbrirCaptura(tester);

      expect(cifra('marcador-nosotros', '0'), findsOneWidget);
      await anotar(tester, 'HR');
      expect(cifra('marcador-nosotros', '1'), findsOneWidget);

      await tocarClave(tester, 'deshacer');
      expect(cifra('marcador-nosotros', '0'), findsOneWidget);
    });

    testApp('las carreras del rival se suman y se quitan', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db);
      await iniciarYAbrirCaptura(tester);

      LiqPressable boton(String clave) =>
          tester.widget<LiqPressable>(find.byKey(ValueKey<String>(clave)));
      // Sin carreras todavía, no hay nada que quitar.
      expect(boton('rival-menos').onPressed, isNull);

      await tocarClave(tester, 'rival-mas');
      await tocarClave(tester, 'rival-mas');
      expect(cifra('marcador-rival', '2'), findsOneWidget);
      expect(find.text('Rival, entrada 1'), findsOneWidget);

      await tocarClave(tester, 'rival-menos');
      expect(cifra('marcador-rival', '1'), findsOneWidget);
    });

    testApp('un visitante no puede anotar carreras rivales antes de batear', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final (_, _, Juego juego) = await prepararJuego(tester, db);
      // Se vuelve visitante: en su primera entrada el rival todavía no batea.
      await tester.runAsync(
        () => (db.update(db.juegos)..where((t) => t.id.equals(juego.id))).write(
          const JuegosCompanion(somosLocales: Value<bool>(false)),
        ),
      );
      await iniciarYAbrirCaptura(tester);

      expect(find.text('Entrada 1, alta'), findsOneWidget);
      expect(
        find.text('Podrás anotar sus carreras al terminar tu primera mitad.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('rival-mas')), findsOneWidget);
      expect(
        tester
            .widget<LiqPressable>(
              find.byKey(const ValueKey<String>('rival-mas')),
            )
            .onPressed,
        isNull,
      );
    });

    testApp('corregir corredores cambia el destino del corredor', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db);
      await iniciarYAbrirCaptura(tester);

      // Sin corredores en base no hay nada que corregir.
      expect(find.byKey(const ValueKey<String>('corregir')), findsNothing);

      await anotar(tester, '1B'); // Ana en primera
      await anotar(tester, '1B'); // Beto en primera; Ana pasa a segunda
      expect(cifra('marcador-nosotros', '0'), findsOneWidget);

      await abrirCorreccion(tester);
      expect(
        find.byKey(const ValueKey<String>('aplicar-correccion')),
        findsOneWidget,
      );
      // La hoja pregunta por Ana, que estaba en primera.
      expect(find.textContaining('ANA EJEMPLO, QUE ESTABA EN'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Anota'),
        ),
      );
      await tester.pumpAndSettle();
      await tocarClave(tester, 'aplicar-correccion');

      expect(
        find.byKey(const ValueKey<String>('aplicar-correccion')),
        findsNothing,
      );
      expect(cifra('marcador-nosotros', '1'), findsOneWidget);
    });

    testApp('una combinación imposible se explica y no cambia nada', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db);
      await iniciarYAbrirCaptura(tester);

      await anotar(tester, '1B');
      await anotar(tester, '1B');
      await abrirCorreccion(tester);
      // Ana "se queda en 1.ª" pero Beto también llega a primera.
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Se queda en 1.ª'),
        ),
      );
      await tester.pumpAndSettle();
      await tocarClave(tester, 'aplicar-correccion');

      expect(
        find.byKey(const ValueKey<String>('aplicar-correccion')),
        findsOne,
      );
      expect(
        find.textContaining('Esa combinación no es posible'),
        findsOneWidget,
      );
    });
  });

  group('HBP, SF y FC', () {
    LiqResultButton boton(WidgetTester tester, String codigo) => tester
        .widget<LiqResultButton>(find.widgetWithText(LiqResultButton, codigo));

    testApp(
      'un bateador golpeado llega a primera y no cuenta como turno al bat',
      (tester) async {
        final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
        await prepararJuego(tester, db);
        await iniciarYAbrirCaptura(tester);

        await anotar(tester, 'HBP'); // Ana, golpeada
        expect(
          find.text('Último turno: Bateador golpeado de Ana Ejemplo'),
          findsOne,
        );
        await anotar(tester, 'Out'); // Beto

        // Ana vuelve a batear: la golpeada no suma ni turno ni hit.
        expect(find.text('Bateando 1.º · hoy 0-0'), findsOneWidget);
      },
    );

    testApp('SF y FC se apagan sin la situación que piden y explican por qué', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db);
      await iniciarYAbrirCaptura(tester);

      // Bases vacías: solo HBP (como los ocho de siempre) está disponible.
      expect(boton(tester, 'HBP').onPressed, isNotNull);
      expect(boton(tester, 'SF').onPressed, isNull);
      expect(boton(tester, 'FC').onPressed, isNull);
      expect(
        find.bySemanticsLabel(
          'Elevado de sacrificio, no disponible: necesita un corredor en '
          'tercera y menos de dos outs',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Jugada de selección, no disponible: necesita al menos un corredor '
          'en base',
        ),
        findsOneWidget,
      );

      await anotar(tester, '1B'); // Ana en primera: ya hay a quién sacar
      expect(boton(tester, 'FC').onPressed, isNotNull);
      expect(boton(tester, 'SF').onPressed, isNull);

      await anotar(tester, '3B'); // Beto: anota Ana y queda en tercera
      expect(boton(tester, 'SF').onPressed, isNotNull);
      handle.dispose();
    });

    testApp(
      'un elevado de sacrificio anota al de tercera y no cuenta como turno',
      (tester) async {
        final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
        await prepararJuego(tester, db);
        await iniciarYAbrirCaptura(tester);

        await anotar(tester, '1B'); // Ana
        await anotar(tester, '3B'); // Beto: anota Ana (1) y queda en tercera
        expect(cifra('marcador-nosotros', '1'), findsOneWidget);

        await anotar(tester, 'SF'); // Ana: elevado, anota Beto
        expect(
          find.text('Último turno: Elevado de sacrificio de Ana Ejemplo'),
          findsOne,
        );
        expect(cifra('marcador-nosotros', '2'), findsOneWidget);
        expect(
          tester.widget<LiqOutsIndicator>(find.byType(LiqOutsIndicator)).outs,
          1,
        );

        await anotar(tester, 'Out'); // Beto
        // Ana tiene un turno al bat (el sencillo): el sacrificio no cuenta.
        expect(find.text('Bateando 1.º · hoy 1-1'), findsOneWidget);
      },
    );

    testApp('una jugada de selección saca al corredor y cuenta como turno', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db);
      await iniciarYAbrirCaptura(tester);

      await anotar(tester, '1B'); // Ana en primera
      await anotar(tester, 'FC'); // Beto: sale Ana, Beto llega a primera
      expect(
        find.text('Último turno: Jugada de selección de Beto Ejemplo'),
        findsOne,
      );
      expect(
        find.bySemanticsLabel('Corredores: Beto Ejemplo en 1.ª'),
        findsOneWidget,
      );
      expect(
        tester.widget<LiqOutsIndicator>(find.byType(LiqOutsIndicator)).outs,
        1,
      );

      await anotar(tester, 'Out'); // Ana
      // Beto: la selección sí es turno al bat, sin hit.
      expect(find.text('Bateando 2.º · hoy 0-1'), findsOneWidget);
      handle.dispose();
    });

    testApp(
      'un elevado de sacrificio no se puede corregir para que nadie anote',
      (tester) async {
        final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
        await prepararJuego(tester, db);
        await iniciarYAbrirCaptura(tester);

        await anotar(tester, '3B'); // Ana en tercera
        await anotar(tester, 'SF'); // Beto: anota Ana
        expect(cifra('marcador-nosotros', '1'), findsOneWidget);

        await abrirCorreccion(tester);
        await tester.tap(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('Se queda en 3.ª'),
          ),
        );
        await tester.pumpAndSettle();
        await tocarClave(tester, 'aplicar-correccion');

        // La hoja sigue abierta con la explicación y el marcador no cambió.
        expect(
          find.byKey(const ValueKey<String>('aplicar-correccion')),
          findsOne,
        );
        expect(
          find.textContaining('Esa combinación no es posible'),
          findsOneWidget,
        );
        expect(
          find.textContaining('elevado de sacrificio necesita que anote'),
          findsOneWidget,
        );
      },
    );
  });

  group('terminar', () {
    testApp(
      'pide confirmación y, al confirmar, muestra el resultado y el box score',
      (tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
        await prepararJuego(tester, db);
        await iniciarYAbrirCaptura(tester);

        await anotar(tester, 'HR'); // Ana: 1-1, una carrera y una impulsada
        await anotar(tester, 'K'); // Beto: ponche
        await tocarClave(tester, 'rival-mas'); // Rival: 1

        await tester.tap(find.byKey(const ValueKey<String>('terminar-juego')));
        await tester.pumpAndSettle();
        expect(find.text('¿Terminar el juego?'), findsOneWidget);
        expect(find.textContaining('1 a 1'), findsOneWidget);

        // Seguir jugando no cambia nada.
        await tester.tap(find.text('Seguir jugando'));
        await tester.pumpAndSettle();
        expect(find.text('Entrada 1, baja'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('terminar-juego')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sí, terminar'));
        await esperarGuardado(tester);

        // Detalle del juego terminado.
        expect(find.text('Empate'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('iniciar-juego')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('continuar-captura')),
          findsNothing,
        );
        expect(find.text('MARCADOR POR ENTRADA'), findsOneWidget);
        expect(find.text('BOX SCORE'), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            'Ana Ejemplo: 1 turno al bat, 1 hit, 1 carrera anotada, '
            '1 impulsada, 0 bases por bolas, 0 ponches',
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(
            'Beto Ejemplo: 1 turno al bat, 0 hits, 0 carreras anotadas, '
            '0 impulsadas, 0 bases por bolas, 1 ponche',
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(
            'Totales: 2 turnos al bat, 1 hit, 1 carrera anotada, '
            '1 impulsada, 0 bases por bolas, 1 ponche',
          ),
          findsOneWidget,
        );
        handle.dispose();
      },
    );

    testApp('la lista muestra el resultado y el marcador del juego terminado', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await prepararJuego(tester, db);
      await iniciarYAbrirCaptura(tester);
      await anotar(tester, 'HR');
      await tester.tap(find.byKey(const ValueKey<String>('terminar-juego')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sí, terminar'));
      await esperarGuardado(tester);
      expect(find.text('Ganado'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(LiqEncabezadoAtras),
          matching: find.byType(LiqPressable),
        ),
      );
      await esperarGuardado(tester);

      expect(find.text('Ganado'), findsOneWidget);
      expect(find.text('1 – 0'), findsOneWidget);
      // Un juego terminado ya no ofrece iniciar ni continuar.
      expect(find.text('Iniciar'), findsNothing);
      expect(find.text('Continuar'), findsNothing);
    });

    testApp(
      'un juego finalizado sin turnos lo explica en vez de una tabla vacía',
      (tester) async {
        final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
        await prepararJuego(tester, db, estado: EstadoJuego.finalizado);
        await irAlDetalle(tester);

        expect(find.text('Todavía no hay turnos anotados.'), findsOneWidget);
        expect(find.text('Empate'), findsOneWidget);
      },
    );
  });

  group('accesibilidad', () {
    for (final Size tamano in tamanos) {
      final String t = '${tamano.width.toInt()}×${tamano.height.toInt()}';

      testApp('captura: áreas táctiles y etiquetas ($t)', (tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        final BaseDeDatos db = await abrirApp(
          tester,
          conEquipo: true,
          tamano: tamano,
        );
        await prepararJuego(tester, db);
        await iniciarYAbrirCaptura(tester);
        await anotar(tester, '1B');
        await anotar(tester, '1B');

        await comprobarGuias(tester);
        handle.dispose();
      });

      testApp('hoja de corrección: áreas táctiles y etiquetas ($t)', (
        tester,
      ) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        final BaseDeDatos db = await abrirApp(
          tester,
          conEquipo: true,
          tamano: tamano,
        );
        await prepararJuego(tester, db);
        await iniciarYAbrirCaptura(tester);
        await anotar(tester, '1B');
        await anotar(tester, '1B');
        await abrirCorreccion(tester);

        await comprobarGuias(tester);
        handle.dispose();
      });

      testApp('detalle de juego terminado: etiquetas y áreas ($t)', (
        tester,
      ) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        final BaseDeDatos db = await abrirApp(
          tester,
          conEquipo: true,
          tamano: tamano,
        );
        await prepararJuego(tester, db);
        await iniciarYAbrirCaptura(tester);
        await anotar(tester, 'HR');
        await tester.tap(find.byKey(const ValueKey<String>('terminar-juego')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sí, terminar'));
        await esperarGuardado(tester);

        await comprobarGuias(tester);
        handle.dispose();
      });
    }

    testApp(
      'captura, corrección y box score no se desbordan con texto al 200 %',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final BaseDeDatos db = await abrirApp(
          tester,
          conEquipo: true,
          tamano: const Size(360, 640),
        );
        await prepararJuego(tester, db);
        await iniciarYAbrirCaptura(tester);
        expect(tester.takeException(), isNull); // captura sin turnos

        await anotar(tester, '1B');
        await anotar(tester, '1B');
        expect(tester.takeException(), isNull); // con corredores

        await abrirCorreccion(tester);
        expect(tester.takeException(), isNull); // hoja de corrección
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('terminar-juego')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull); // confirmación
        await tester.tap(find.text('Sí, terminar'));
        await esperarGuardado(tester);
        expect(tester.takeException(), isNull); // detalle terminado

        await tester.scrollUntilVisible(
          find.text('BOX SCORE'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull); // box score
      },
    );
  });

  group('regla de misericordia', () {
    /// Un juego en curso con tres entradas completas (nueve outs) y [rival]
    /// carreras del rival en la primera.
    Future<void> abrirConRival(WidgetTester tester, int rival) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final (Jugador ana, _, Juego juego) = await prepararJuego(
        tester,
        db,
        estado: EstadoJuego.enCurso,
      );
      await sembrarTurnos(
        tester,
        db,
        juego,
        <(String, TipoResultado)>[
          for (int i = 0; i < 9; i++) (ana.id, TipoResultado.out),
        ],
        carrerasRival: <int>[rival],
      );
      await irAlDetalle(tester);
      await tocarClave(tester, 'continuar-captura');
    }

    testApp(
      '15 carreras de diferencia tras la 3.ª entrada avisa y deja terminar',
      (tester) async {
        await abrirConRival(tester, 15);

        expect(
          find.byKey(const ValueKey<String>('aviso-misericordia')),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'Van perdiendo por 15 carreras con 3 entradas completas',
          ),
          findsOneWidget,
        );

        await tocarClave(tester, 'terminar-por-misericordia');
        expect(find.text('¿Terminar el juego?'), findsOneWidget);
        expect(find.textContaining('0 a 15'), findsOneWidget);
      },
    );

    testApp('con una carrera menos no hay aviso', (tester) async {
      await abrirConRival(tester, 14);

      expect(
        find.byKey(const ValueKey<String>('aviso-misericordia')),
        findsNothing,
      );
    });
  });

  group('robo de base', () {
    // Un Galaxy A55 mide 384 × 832 dp: la zona que se desplaza no alcanzaba a
    // mostrar el botón debajo del diamante y nadie lo veía.
    for (final Size tamano in const <Size>[Size(384, 832), Size(360, 640)]) {
      testApp('el botón de robo y el de corregir se ven sin desplazar en '
          '${tamano.width.toInt()} × ${tamano.height.toInt()}', (tester) async {
        final BaseDeDatos db = await abrirApp(
          tester,
          conEquipo: true,
          tamano: tamano,
        );
        await prepararJuego(tester, db);
        await iniciarYAbrirCaptura(tester);

        await anotar(tester, '1B'); // Ana en primera
        await anotar(tester, '1B'); // Ana en segunda, Beto en primera

        for (final String clave in <String>['robo', 'corregir']) {
          final Finder boton = find.byKey(ValueKey<String>(clave));
          expect(boton, findsOneWidget, reason: clave);
          final Rect r = tester.getRect(boton);
          expect(r.top, greaterThanOrEqualTo(0), reason: clave);
          expect(r.bottom, lessThanOrEqualTo(tamano.height), reason: clave);
          expect(r.left, greaterThanOrEqualTo(0), reason: clave);
          expect(r.right, lessThanOrEqualTo(tamano.width), reason: clave);
        }
        // Se puede tocar tal cual, sin desplazar nada.
        await tester.tap(find.byKey(const ValueKey<String>('robo')));
        await esperarGuardado(tester);
        expect(find.text('¿Quién intenta robar y qué pasó?'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    Future<void> tocarRobo(WidgetTester tester) async {
      await tocarConScroll(tester, find.byKey(const ValueKey<String>('robo')));
      await esperarGuardado(tester);
    }

    testApp(
      'sin corredores no hay robo; con uno, se anota sin gastar el turno',
      (tester) async {
        final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
        final (Jugador ana, _, _) = await prepararJuego(tester, db);
        await iniciarYAbrirCaptura(tester);

        expect(find.byKey(const ValueKey<String>('robo')), findsNothing);

        await anotar(tester, '1B'); // Ana llega a primera; ahora batea Beto
        expect(find.text('Beto Ejemplo'), findsOneWidget);
        await tocarRobo(tester);
        expect(find.text('¿Quién intenta robar y qué pasó?'), findsOneWidget);
        await tocarClave(tester, 'robo-ok-${ana.id}');

        // Sigue bateando Beto: un robo no es un turno al bat.
        expect(find.text('Beto Ejemplo'), findsOneWidget);
        expect(
          find.text('Último turno: Robo de base de Ana Ejemplo'),
          findsOneWidget,
        );
        // Un robo no se corrige: se deshace.
        expect(find.byKey(const ValueKey<String>('corregir')), findsNothing);

        // Ana, ya en segunda, puede robar tercera y ser out: cuenta un out.
        await tocarRobo(tester);
        await tocarClave(tester, 'robo-out-${ana.id}');
        expect(find.byKey(const ValueKey<String>('robo')), findsNothing);
        expect(find.text('Beto Ejemplo'), findsOneWidget);

        await tocarClave(tester, 'deshacer'); // quita el out al robar
        expect(find.byKey(const ValueKey<String>('robo')), findsOneWidget);
      },
    );
  });
}
