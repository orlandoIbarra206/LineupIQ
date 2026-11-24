import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lineupiq/app/lineup_app.dart';
import 'package:lineupiq/app/proveedores.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/design_system/design_system.dart';

/// Recorre la app como lo haría un entrenador, de punta a punta y sin datos
/// previos: crea el equipo, agrega jugadores, programa un juego con su orden al
/// bat, lo inicia, captura turnos (con deshacer y una corrección), anota las
/// carreras del rival, lo termina y revisa el resultado y el box score.
///
/// Usa una base de datos en memoria: no toca los datos reales del dispositivo.
///
///     flutter test integration_test/juego_completo_test.dart -d emulator-5554
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('del primer uso al box score de un juego terminado', (
    WidgetTester tester,
  ) async {
    final BaseDeDatos db = BaseDeDatos(NativeDatabase.memory());
    addTearDown(db.close);

    // En un dispositivo el reloj es real: las consultas a la base avanzan solas
    // y basta con dejar pasar un momento antes de revisar la pantalla.
    Future<void> esperar() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
    }

    void paso(String texto) => debugPrint('PASO: $texto');

    Future<void> tocar(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await esperar();
    }

    Future<void> tocarClave(String clave) =>
        tocar(find.byKey(ValueKey<String>(clave)));

    Future<void> anotar(String codigo) =>
        tocar(find.widgetWithText(LiqResultButton, codigo));

    Future<void> irA(String pestana) => tocar(
      find.descendant(of: find.byType(LiqNavBar), matching: find.text(pestana)),
    );

    Future<void> agregarJugador(String nombre, String numero) async {
      await tocarClave('agregar-jugador');
      await tester.enterText(
        find.byKey(const ValueKey<String>('nombre-jugador')),
        nombre,
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('numero-jugador')),
        numero,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Shortstop'));
      await tester.pumpAndSettle();
      await tocarClave('guardar-jugador');
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [baseDeDatosProvider.overrideWithValue(db)],
        child: const LineupIqApp(),
      ),
    );
    await esperar();

    paso('1 primer uso');
    // 1. Primer uso: crear el equipo.
    expect(find.text('Crea tu equipo'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Halcones de Ejemplo');
    await tester.tap(find.text('Slowpitch'));
    await tester.pumpAndSettle();
    await tocar(find.text('Crear equipo'));
    expect(find.text('Tu equipo no tiene jugadores'), findsOneWidget);

    paso('2 jugadores');
    // 2. Dos jugadores.
    await agregarJugador('Ana Ejemplo', '7');
    await agregarJugador('Beto Ejemplo', '12');
    expect(find.text('2 jugadores'), findsOneWidget);

    paso('3 programar juego');
    // 3. Programar el juego con el orden al bat.
    await irA('Juegos');
    await tocarClave('nuevo-juego');
    await tester.enterText(
      find.byKey(const ValueKey<String>('rival-juego')),
      'Cuervos',
    );
    await tester.pumpAndSettle();
    paso('orden');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tocarClave('fila-orden');
    await tocarClave('agregar-a-todos');
    await tocarClave('orden-listo');
    await tocarClave('guardar-juego');
    expect(find.text('vs Cuervos'), findsOneWidget);
    expect(find.text('Programado'), findsOneWidget);

    paso('4 iniciar y capturar');
    // 4. Iniciar desde la lista y capturar.
    await tester.tap(find.text('Iniciar'));
    await esperar();
    expect(find.text('Entrada 1, baja'), findsOneWidget);
    expect(find.text('Ana Ejemplo'), findsOneWidget);

    await anotar('1B'); // Ana sencillo
    expect(find.text('Beto Ejemplo'), findsOneWidget);
    await tocarClave('deshacer'); // se equivocó: era otro resultado
    expect(find.text('Ana Ejemplo'), findsOneWidget);
    await anotar('2B'); // Ana doble (ahora sí)
    await anotar('1B'); // Beto sencillo: Ana pasa a tercera por regla estándar

    // Corregir: Ana anota con el sencillo de Beto.
    await tocarClave('corregir');
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Anota'),
      ),
    );
    await tester.pumpAndSettle();
    await tocarClave('aplicar-correccion');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('marcador-nosotros')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );

    // Carreras del rival: dos en la primera entrada.
    await tocarClave('rival-mas');
    await tocarClave('rival-mas');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('marcador-rival')),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );

    paso('5 terminar');
    // 5. Terminar: confirmar y ver el resultado.
    await tocarClave('terminar-juego');
    expect(find.text('¿Terminar el juego?'), findsOneWidget);
    await tocar(find.text('Sí, terminar'));

    expect(find.text('Perdido'), findsOneWidget);
    expect(find.text('MARCADOR POR ENTRADA'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('BOX SCORE'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('BOX SCORE'), findsOneWidget);
    expect(find.text('Totales'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 6. En la lista, el juego terminado muestra su resultado.
    await tocar(
      find.descendant(
        of: find.byType(LiqEncabezadoAtras),
        matching: find.byType(LiqPressable),
      ),
    );
    expect(find.text('1 – 2'), findsOneWidget);
    expect(find.text('Perdido'), findsOneWidget);

    // 7. Las estadísticas salen solas de lo capturado: Ana y Beto bateron
    // dos hits en dos turnos (AVG 1.000) y solo hay un juego (una semana).
    paso('7 estadísticas');
    await irA('Stats');
    expect(find.text('Estadísticas'), findsOneWidget);
    expect(find.text('Con 2 turnos al bat en 1 juego'), findsOneWidget);
    expect(find.text('1.000'), findsWidgets);
    expect(
      find.text(
        'Hacen falta turnos en al menos dos semanas distintas para ver la '
        'tendencia.',
      ),
      findsOneWidget,
    );

    await irA('Equipo');
    expect(find.text('AVG: Temporada'), findsOneWidget);
    expect(find.text('1.000'), findsNWidgets(2));

    // El perfil de Ana; con menos de 3 turnos nadie es "mejor del equipo".
    await tocar(find.text('Ana Ejemplo'));
    expect(find.text('AVG DE TEMPORADA'), findsOneWidget);
    expect(find.text('Mejor del equipo'), findsNothing);
    await tocar(
      find.descendant(
        of: find.byType(LiqEncabezadoAtras),
        matching: find.byType(LiqPressable),
      ),
    );

    // Inicio: el récord (0 ganados, 1 perdido) y el último juego.
    await irA('Inicio');
    expect(find.text('0-1'), findsOneWidget);
    expect(find.text('ÚLTIMO JUEGO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
