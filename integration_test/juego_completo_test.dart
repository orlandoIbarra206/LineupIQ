import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lineupiq/app/lineup_app.dart';
import 'package:lineupiq/app/proveedores.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/data/derivador_pbkdf2.dart';
import 'package:lineupiq/core/data/repositorio_autenticacion_local.dart';
import 'package:lineupiq/core/data/repositorio_preferencia_drift.dart';
import 'package:lineupiq/design_system/design_system.dart';

import '../test/support/nube_falsa.dart';

/// Recorre la app como lo haría un entrenador, de punta a punta y sin datos
/// previos: crea el equipo, agrega jugadores, programa un juego con su orden al
/// bat, lo inicia, captura turnos (con deshacer y una corrección), anota las
/// carreras del rival, lo termina y revisa el resultado y el box score.
///
/// Usa una base de datos en memoria y una nube de mentira: no toca los datos
/// reales del dispositivo ni crea cuentas en Firebase.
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

    /// El hash de la contraseña corre en otro hilo y tarda del orden de un
    /// segundo: se espera (con un límite) a que aparezca lo que debe mostrar.
    Future<void> esperarA(Finder finder, {int segundos = 20}) async {
      for (int i = 0; i < segundos * 5; i++) {
        if (finder.evaluate().isNotEmpty) return;
        await Future<void>.delayed(const Duration(milliseconds: 200));
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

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

    // La cuenta usa el hash real (150 000 iteraciones, en otro hilo) y envuelve
    // la llave de verdad; solo la base es en memoria, así que no hay archivo que
    // cifrar (eso lo prueba `base_cifrada_test`) y las preferencias de la cuenta
    // van en esa misma base en vez de en el archivo `acceso.json` del teléfono.
    final RepositorioAutenticacionLocal cuenta = RepositorioAutenticacionLocal(
      RepositorioPreferenciaDrift(db, DateTime.now),
      const DerivadorPbkdf2EnHilo(),
      DateTime.now,
      iteracionesCodigo:
          RepositorioAutenticacionLocal.iteracionesCodigoPorOmision,
      cifrarBase: (_) async {},
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          baseDeDatosProvider.overrideWithValue(db),
          autenticacionRepositorioProvider.overrideWithValue(cuenta),
          preferenciaAccesoProvider.overrideWithValue(
            RepositorioPreferenciaDrift(db, DateTime.now),
          ),
          cuentaNubeProvider.overrideWithValue(CuentaNubeFalsa()),
          almacenNubeProvider.overrideWithValue(AlmacenNubeFalso()),
        ],
        child: const LineupIqApp(),
      ),
    );
    await esperar();

    paso('1 primer uso: crear la cuenta y el equipo');
    // 1. Primer uso, sin datos: crear la cuenta y el equipo con nombre de
    // usuario, correo, contraseña y nombre del equipo, con el aviso de dónde se
    // guardan los datos a la vista. La contraseña se guarda con el hash real
    // (150 000 iteraciones, en otro hilo): aquí se mide cuánto tarda en el
    // dispositivo.
    expect(find.text('Crea tu cuenta y tu equipo'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('aviso-modo-local')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('usuario-cuenta')),
      'Entrenador Ejemplo',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('correo-cuenta')),
      'entrenador@ejemplo.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('contrasena-cuenta')),
      'clave-de-prueba-1',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('equipo-cuenta')),
      'Halcones de Ejemplo',
    );
    await tester.pumpAndSettle();
    final Stopwatch crear = Stopwatch()..start();
    await tocarClave('crear-cuenta');
    await esperarA(find.text('Tu equipo no tiene jugadores'));
    debugPrint(
      'PASO: crear cuenta (2 hashes) tardó ${crear.elapsedMilliseconds} ms',
    );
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

    // Robo de base: Beto, en primera, roba segunda. No es un turno al bat: sigue
    // el mismo bateador y los turnos de Ana y Beto no cambian (se comprueba más
    // abajo en las estadísticas).
    paso('4b robo de base');
    await tocarClave('robo');
    await tocar(find.text('Robó'));
    expect(
      find.text('Último turno: Robo de base de Beto Ejemplo'),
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
    // El robo no es turno al bat, pero sí sale como nota al pie del box score.
    await tester.scrollUntilVisible(
      find.textContaining('Bases robadas (SB): Beto Ejemplo'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('Bases robadas (SB): Beto Ejemplo'),
      findsOneWidget,
    );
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

    // 8. Seguridad: al cerrar la sesión hace falta la contraseña. Una
    // equivocada no entra y dice cuántos intentos quedan; la correcta abre la
    // app otra vez, en la pantalla donde se estaba (Ajustes).
    paso('8 cerrar sesión y volver a entrar');
    await tocarClave('abrir-ajustes');
    await tocarClave('cerrar-sesion');
    await tocar(find.text('Sí, cerrar sesión'));
    expect(find.text('Hola, Entrenador Ejemplo'), findsOneWidget);
    expect(find.byType(LiqNavBar), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey<String>('contrasena-bloqueo')),
      'una-contrasena-equivocada',
    );
    await tester.pumpAndSettle();
    final Stopwatch mala = Stopwatch()..start();
    await tocarClave('entrar');
    final Finder incorrecta = find.text(
      'Contraseña incorrecta. Te quedan 4 intentos antes de tener que '
      'esperar.',
    );
    await esperarA(incorrecta);
    debugPrint(
      'PASO: contraseña incorrecta tardó ${mala.elapsedMilliseconds} ms',
    );
    expect(incorrecta, findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('contrasena-bloqueo')),
      'clave-de-prueba-1',
    );
    await tester.pumpAndSettle();
    final Stopwatch buena = Stopwatch()..start();
    await tocarClave('entrar');
    await esperarA(find.text('Ajustes'));
    debugPrint(
      'PASO: contraseña correcta tardó ${buena.elapsedMilliseconds} ms',
    );
    expect(find.text('Hola, Entrenador Ejemplo'), findsNothing);
    expect(find.text('Ajustes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
