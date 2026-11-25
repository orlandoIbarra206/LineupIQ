import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/app/enrutador.dart';
import 'package:lineupiq/app/rutas.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/domain/acceso.dart';
import 'package:lineupiq/design_system/design_system.dart';

import 'support/app_de_pruebas.dart';

void main() {
  group('redirigir', () {
    const AsyncValue<EstadoAcceso> cargando = AsyncLoading<EstadoAcceso>();
    const AsyncValue<EstadoAcceso> sinCuenta = AsyncData<EstadoAcceso>(
      SinCuenta(),
    );
    const AsyncValue<EstadoAcceso> bloqueada = AsyncData<EstadoAcceso>(
      Bloqueada(usuario: 'Ana'),
    );
    const AsyncValue<EstadoAcceso> abierta = AsyncData<EstadoAcceso>(
      Abierta(usuario: 'Ana'),
    );
    const AsyncValue<Object?> sinEquipo = AsyncData<Object?>(null);
    const AsyncValue<Object?> conEquipo = AsyncData<Object?>('equipo');
    final AsyncValue<Object?> equipoConFalla = AsyncError<Object?>(
      StateError('x'),
      StackTrace.empty,
    );
    final AsyncValue<EstadoAcceso> accesoConFalla = AsyncError<EstadoAcceso>(
      StateError('x'),
      StackTrace.empty,
    );

    test('mientras abre la base va a la pantalla de carga', () {
      expect(
        redirigir(const AsyncLoading<Object?>(), abierta, Rutas.inicio),
        Rutas.cargando,
      );
      expect(
        redirigir(const AsyncLoading<Object?>(), abierta, Rutas.cargando),
        isNull,
      );
      // Con el equipo listo pero la cuenta todavía no, también espera.
      expect(redirigir(conEquipo, cargando, Rutas.inicio), Rutas.cargando);
    });

    test('si la base falla va a la pantalla de error', () {
      expect(redirigir(equipoConFalla, abierta, Rutas.inicio), Rutas.error);
      expect(redirigir(equipoConFalla, abierta, Rutas.error), isNull);
      expect(redirigir(conEquipo, accesoConFalla, Rutas.inicio), Rutas.error);
    });

    test('sin cuenta todo lleva a crearla, haya equipo o no', () {
      for (final AsyncValue<Object?> equipo in <AsyncValue<Object?>>[
        sinEquipo,
        conEquipo,
      ]) {
        for (final String ruta in <String>[
          Rutas.inicio,
          Rutas.juegos,
          Rutas.ajustes,
          Rutas.bloqueo,
          Rutas.codigo,
        ]) {
          expect(
            redirigir(equipo, sinCuenta, ruta),
            Rutas.bienvenida,
            reason: ruta,
          );
        }
        expect(redirigir(equipo, sinCuenta, Rutas.bienvenida), isNull);
      }
    });

    test('con la cuenta bloqueada todo lleva al bloqueo, haya equipo o no', () {
      for (final AsyncValue<Object?> equipo in <AsyncValue<Object?>>[
        sinEquipo,
        conEquipo,
      ]) {
        for (final String ruta in <String>[
          Rutas.inicio,
          Rutas.juegos,
          Rutas.ajustes,
          Rutas.ajustesSeguridad,
          Rutas.bienvenida,
          Rutas.codigo,
        ]) {
          expect(
            redirigir(equipo, bloqueada, ruta),
            Rutas.bloqueo,
            reason: ruta,
          );
        }
        expect(redirigir(equipo, bloqueada, Rutas.bloqueo), isNull);
        // Recuperar con el código es parte del bloqueo.
        expect(redirigir(equipo, bloqueada, Rutas.recuperar), isNull);
      }
    });

    test('un código por mostrar manda a su pantalla y no deja salir', () {
      for (final AsyncValue<Object?> equipo in <AsyncValue<Object?>>[
        sinEquipo,
        conEquipo,
      ]) {
        expect(
          redirigir(equipo, abierta, Rutas.inicio, codigoPendiente: true),
          Rutas.codigo,
        );
        expect(
          redirigir(equipo, abierta, Rutas.bienvenida, codigoPendiente: true),
          Rutas.codigo,
        );
        expect(
          redirigir(equipo, abierta, Rutas.codigo, codigoPendiente: true),
          isNull,
        );
      }
    });

    test('con la sesión abierta y sin equipo hay que crear el equipo', () {
      expect(redirigir(sinEquipo, abierta, Rutas.inicio), Rutas.bienvenida);
      expect(redirigir(sinEquipo, abierta, Rutas.juegos), Rutas.bienvenida);
      expect(redirigir(sinEquipo, abierta, Rutas.bienvenida), isNull);
    });

    test('con la sesión abierta y equipo se usa la app', () {
      expect(redirigir(conEquipo, abierta, Rutas.juegos), isNull);
      expect(redirigir(conEquipo, abierta, Rutas.ajustes), isNull);
      expect(redirigir(conEquipo, abierta, Rutas.ajustesEquipo), isNull);
      expect(redirigir(conEquipo, abierta, Rutas.ajustesSeguridad), isNull);
      expect(redirigir(conEquipo, abierta, Rutas.jugadorNuevo), isNull);
    });

    test(
      'el primer uso termina en Equipo y la carga y el bloqueo en Inicio',
      () {
        expect(redirigir(conEquipo, abierta, Rutas.bienvenida), Rutas.equipo);
        expect(redirigir(conEquipo, abierta, Rutas.cargando), Rutas.inicio);
        expect(redirigir(conEquipo, abierta, Rutas.error), Rutas.inicio);
        expect(redirigir(conEquipo, abierta, Rutas.bloqueo), Rutas.inicio);
        expect(redirigir(conEquipo, abierta, Rutas.recuperar), Rutas.inicio);
        // Un código ya guardado devuelve a Equipo (primer uso)...
        expect(redirigir(conEquipo, abierta, Rutas.codigo), Rutas.equipo);
      },
    );

    test('al desbloquear se vuelve a donde se estaba', () {
      expect(
        redirigir(conEquipo, abierta, Rutas.bloqueo, retorno: '/juegos/abc'),
        '/juegos/abc',
      );
      expect(
        redirigir(conEquipo, abierta, Rutas.recuperar, retorno: Rutas.stats),
        Rutas.stats,
      );
      expect(
        redirigir(
          conEquipo,
          abierta,
          Rutas.codigo,
          retorno: Rutas.ajustesSeguridad,
        ),
        Rutas.ajustesSeguridad,
      );
      expect(
        redirigir(conEquipo, abierta, Rutas.cargando, retorno: Rutas.juegos),
        Rutas.juegos,
      );
    });
  });

  group('flujo de la app', () {
    testApp('sin cuenta arranca en "Crea tu cuenta y tu equipo"', (
      tester,
    ) async {
      await abrirApp(tester, acceso: AccesoInicial.sinCuenta);

      expect(find.text('Crea tu cuenta y tu equipo'), findsOneWidget);
      expect(find.text('Crear cuenta y equipo'), findsOneWidget);
      // Solo tres datos: usuario, contraseña y nombre del equipo.
      expect(find.byType(TextField), findsNWidgets(3));
      expect(find.text('Nombre de usuario'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
      expect(find.text('Nombre del equipo'), findsOneWidget);
      // Sin datos de ejemplo ni barra de pestañas todavía.
      expect(find.byType(LiqNavBar), findsNothing);
    });

    testApp('con la cuenta bloqueada abre pidiendo la contraseña', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true, acceso: AccesoInicial.bloqueada);

      expect(find.text('Hola, $usuarioDePrueba'), findsOneWidget);
      expect(find.byType(LiqNavBar), findsNothing);
      expect(find.text('Aquí verás tu próximo juego'), findsNothing);
    });

    testApp('con cuenta pero sin equipo pide crear el equipo', (tester) async {
      await abrirApp(tester);

      expect(find.text('Crea tu equipo'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget); // solo el nombre
      expect(find.byType(LiqNavBar), findsNothing);
    });

    testApp('con los datos vacíos muestra los errores y no crea nada', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(
        tester,
        acceso: AccesoInicial.sinCuenta,
      );

      await tester.tap(find.text('Crear cuenta y equipo'));
      await tester.pumpAndSettle();

      expect(find.text('Escribe tu nombre de usuario.'), findsOneWidget);
      expect(find.text('Escribe una contraseña.'), findsOneWidget);
      expect(find.text('Escribe el nombre del equipo.'), findsOneWidget);
      expect(find.text('Crea tu cuenta y tu equipo'), findsOneWidget);
      expect(await tester.runAsync(() => db.select(db.equipos).get()), isEmpty);
      expect(
        await tester.runAsync(() => db.select(db.preferencias).get()),
        isEmpty,
      );
    });

    testApp('crear la cuenta pasa por el código y termina en Equipo', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(
        tester,
        acceso: AccesoInicial.sinCuenta,
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('usuario-cuenta')),
        '  Ana Pérez ',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('contrasena-cuenta')),
        'clave-segura-1',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('equipo-cuenta')),
        '  Halcones de Ejemplo ',
      );
      await tester.pump();
      await tester.tap(find.text('Crear cuenta y equipo'));
      await esperarDatos(tester);

      // Antes de usar la app hay que ver y confirmar el código de recuperación.
      expect(find.text('Guarda tu código de recuperación'), findsOneWidget);
      expect(find.byType(LiqNavBar), findsNothing);
      final String codigo = <String>[
        for (int i = 0; i < 4; i++)
          tester
              .widget<Text>(find.byKey(ValueKey<String>('codigo-grupo-$i')))
              .data!,
      ].join('-');
      expect(codigo, matches(RegExp(r'^[A-Z2-9]{4}(-[A-Z2-9]{4}){3}$')));

      await tester.tap(find.byKey(const ValueKey<String>('codigo-guardado')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('codigo-continuar')));
      await esperarDatos(tester);

      for (final String etiqueta in <String>[
        'Inicio',
        'Juegos',
        'Equipo',
        'Stats',
        'Lineup',
      ]) {
        expect(
          find.descendant(
            of: find.byType(LiqNavBar),
            matching: find.text(etiqueta),
          ),
          findsOneWidget,
          reason: etiqueta,
        );
      }
      // Aterriza en Equipo: nombre del equipo, modalidad y la acción siguiente.
      expect(find.text('Halcones de Ejemplo'), findsOneWidget);
      expect(find.text('Slowpitch'), findsOneWidget);
      expect(find.text('Tu equipo no tiene jugadores'), findsOneWidget);
      expect(find.text('Agregar jugador'), findsOneWidget);

      final List<EquipoFila> equipos = (await tester.runAsync(
        () => db.select(db.equipos).get(),
      ))!;
      expect(equipos, hasLength(1));
      expect(equipos.single.nombre, 'Halcones de Ejemplo'); // sin espacios
      expect(equipos.single.tipoJuego, 'SLOWPITCH'); // se cambia en Ajustes
      final Map<String, String> prefs = <String, String>{
        for (final PreferenciaFila f in (await tester.runAsync(
          () => db.select(db.preferencias).get(),
        ))!)
          f.clave: f.valor,
      };
      expect(prefs['cuenta.usuario'], 'Ana Pérez'); // sin espacios
      // La contraseña y el código solo existen como huella.
      for (final MapEntry<String, String> e in prefs.entries) {
        expect(e.value, isNot(contains('clave-segura-1')), reason: e.key);
        expect(e.value, isNot(contains(codigo.replaceAll('-', ''))));
      }
    });

    testApp('el código no se puede saltar: hay que confirmar que se guardó', (
      tester,
    ) async {
      await abrirApp(tester, acceso: AccesoInicial.sinCuenta);
      await tester.enterText(
        find.byKey(const ValueKey<String>('usuario-cuenta')),
        'Ana',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('contrasena-cuenta')),
        'clave-segura-1',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('equipo-cuenta')),
        'Halcones de Ejemplo',
      );
      await tester.pump();
      await tester.tap(find.text('Crear cuenta y equipo'));
      await esperarDatos(tester);

      // El botón está apagado hasta marcar la confirmación.
      final Finder continuar = find.byKey(
        const ValueKey<String>('codigo-continuar'),
      );
      await tester.tap(continuar, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Guarda tu código de recuperación'), findsOneWidget);

      // La flecha de regreso del sistema tampoco saca de aquí.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Guarda tu código de recuperación'), findsOneWidget);
    });

    testApp('con equipo y la sesión abierta abre directo en Inicio', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);

      expect(find.text('Crea tu cuenta y tu equipo'), findsNothing);
      expect(find.text('Aquí verás tu próximo juego'), findsOneWidget);
    });

    testApp('cambiar de pestaña muestra el estado vacío de cada una', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);

      final Map<String, String> pestanas = <String, String>{
        'Juegos': 'Todavía no hay juegos',
        'Equipo': 'Tu equipo no tiene jugadores',
        'Stats': 'Sin estadísticas todavía',
        'Lineup': 'Sin orden al bat',
        'Inicio': 'Aquí verás tu próximo juego',
      };
      for (final MapEntry<String, String> e in pestanas.entries) {
        await tester.tap(
          find.descendant(
            of: find.byType(LiqNavBar),
            matching: find.text(e.key),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(e.value), findsOneWidget, reason: e.key);
      }
    });
  });
}
