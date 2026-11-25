import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/app/proveedores.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/data/repositorio_preferencia_drift.dart';
import 'package:lineupiq/design_system/design_system.dart';

import '../../../support/app_de_pruebas.dart';

const ValueKey<String> campoContrasena = ValueKey<String>('contrasena-bloqueo');
const ValueKey<String> botonEntrar = ValueKey<String>('entrar');
const ValueKey<String> botonOlvide = ValueKey<String>('olvide-contrasena');
const ValueKey<String> mensajeBloqueo = ValueKey<String>('mensaje-bloqueo');

const ValueKey<String> campoCodigo = ValueKey<String>('codigo-recuperar');
const ValueKey<String> campoNueva = ValueKey<String>('contrasena-recuperar');
const ValueKey<String> botonRestablecer = ValueKey<String>('restablecer');
const ValueKey<String> mensajeRecuperar = ValueKey<String>('mensaje-recuperar');

const ValueKey<String> avisoModoLocal = ValueKey<String>('aviso-modo-local');
const ValueKey<String> cubierta = ValueKey<String>('cubierta-privacidad');

const String textoAviso =
    'Modo local: tu cuenta y tus datos viven solo en este teléfono, sin nube. '
    'Si olvidas la contraseña, solo el código de recuperación te deja volver '
    'a entrar.';

/// Escribe en un campo. Si la lista todavía no lo construyó (queda fuera de la
/// pantalla en un teléfono chico) la desplaza hasta él, como haría la persona.
Future<void> escribir(WidgetTester tester, Key campo, String texto) async {
  final Finder campoFinder = find.byKey(campo);
  if (campoFinder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      campoFinder,
      100,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.enterText(campoFinder, texto);
  await tester.pump();
}

Future<void> tocar(WidgetTester tester, Key clave) async {
  await tester.tap(find.byKey(clave));
  await esperarDatos(tester);
}

/// Se equivoca con la contraseña desde la pantalla de bloqueo.
Future<void> equivocarse(
  WidgetTester tester, [
  String clave = 'mala-clave',
]) async {
  await escribir(tester, campoContrasena, clave);
  await tocar(tester, botonEntrar);
}

/// El código que muestra la pantalla "Guarda tu código de recuperación".
String leerCodigo(WidgetTester tester) => <String>[
  for (int i = 0; i < 4; i++)
    tester.widget<Text>(find.byKey(ValueKey<String>('codigo-grupo-$i'))).data!,
].join('-');

const List<Size> tamanos = <Size>[
  Size(360, 640),
  Size(390, 844),
  Size(430, 932),
];

void main() {
  group('bloqueo', () {
    testApp('abre pidiendo la contraseña, con el nombre y sin pestañas', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true, acceso: AccesoInicial.bloqueada);

      expect(find.text('Hola, $usuarioDePrueba'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
      expect(find.text('Entrar'), findsOneWidget);
      expect(find.text('Olvidé mi contraseña'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget); // solo la contraseña
      expect(find.byType(LiqNavBar), findsNothing);
      expect(find.text('Aquí verás tu próximo juego'), findsNothing);
    });

    testApp('la contraseña correcta abre la app en Inicio', (tester) async {
      await abrirApp(tester, conEquipo: true, acceso: AccesoInicial.bloqueada);

      await escribir(tester, campoContrasena, contrasenaDePrueba);
      await tocar(tester, botonEntrar);

      expect(find.text('Aquí verás tu próximo juego'), findsOneWidget);
      expect(find.byType(LiqNavBar), findsOneWidget);
      expect(find.text('Entrar'), findsNothing);
    });

    testApp('Enter en el teclado también entra', (tester) async {
      await abrirApp(tester, conEquipo: true, acceso: AccesoInicial.bloqueada);

      await escribir(tester, campoContrasena, contrasenaDePrueba);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await esperarDatos(tester);

      expect(find.text('Aquí verás tu próximo juego'), findsOneWidget);
    });

    testApp(
      'una contraseña incorrecta dice cuántos intentos quedan y se borra',
      (tester) async {
        await abrirApp(
          tester,
          conEquipo: true,
          acceso: AccesoInicial.bloqueada,
        );

        await equivocarse(tester);

        expect(
          find.text(
            'Contraseña incorrecta. Te quedan 4 intentos antes de tener que '
            'esperar.',
          ),
          findsOneWidget,
        );
        expect(find.byType(LiqNavBar), findsNothing);
        // Lo escrito no se queda en el campo.
        final EditableText editable = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(campoContrasena),
            matching: find.byType(EditableText),
          ),
        );
        expect(editable.controller.text, isEmpty);

        await equivocarse(tester);
        await equivocarse(tester);
        await equivocarse(tester);
        expect(
          find.text(
            'Contraseña incorrecta. Te queda 1 intento antes de tener que '
            'esperar.',
          ),
          findsOneWidget,
        );
      },
    );

    testApp(
      'el campo vacío pide escribir la contraseña y no cuenta como intento',
      (tester) async {
        final BaseDeDatos db = await abrirApp(
          tester,
          conEquipo: true,
          acceso: AccesoInicial.bloqueada,
        );

        await tester.tap(find.byKey(botonEntrar));
        await tester.pumpAndSettle();

        expect(find.text('Escribe una contraseña.'), findsOneWidget);
        final List<PreferenciaFila> filas = (await tester.runAsync(
          () => db.select(db.preferencias).get(),
        ))!;
        expect(
          filas.map((PreferenciaFila f) => f.clave),
          isNot(contains('acceso.fallos')),
        );
      },
    );

    testApp('tras cinco fallos hay que esperar con cuenta regresiva', (
      tester,
    ) async {
      DateTime hora = DateTime.utc(2026, 6, 1, 12);
      await abrirApp(
        tester,
        conEquipo: true,
        acceso: AccesoInicial.bloqueada,
        reloj: () => hora,
      );

      for (int i = 0; i < 5; i++) {
        await equivocarse(tester);
      }

      expect(
        find.text('Demasiados intentos. Vuelve a intentarlo en 0:30.'),
        findsOneWidget,
      );
      // Con la espera en marcha el botón está apagado, aunque la contraseña
      // fuera la correcta.
      expect(
        tester.widget<LiqButton>(find.byKey(botonEntrar)).onPressed,
        isNull,
      );

      hora = hora.add(const Duration(seconds: 10));
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.text('Demasiados intentos. Vuelve a intentarlo en 0:20.'),
        findsOneWidget,
      );

      // Pasada la espera se puede volver a intentar y entrar.
      hora = hora.add(const Duration(seconds: 25));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Demasiados intentos'), findsNothing);
      expect(
        tester.widget<LiqButton>(find.byKey(botonEntrar)).onPressed,
        isNotNull,
      );
      await escribir(tester, campoContrasena, contrasenaDePrueba);
      await tocar(tester, botonEntrar);
      expect(find.byType(LiqNavBar), findsOneWidget);
    });

    testApp('la contraseña se oculta y el ojo la muestra', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true, acceso: AccesoInicial.bloqueada);
      bool oculta() => tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(campoContrasena),
              matching: find.byType(EditableText),
            ),
          )
          .obscureText;

      expect(oculta(), isTrue);
      await tester.tap(find.bySemanticsLabel('Mostrar contraseña'));
      await tester.pump();
      expect(oculta(), isFalse);
      await tester.tap(find.bySemanticsLabel('Ocultar contraseña'));
      await tester.pump();
      expect(oculta(), isTrue);
      handle.dispose();
    });

    testApp(
      'el teclado no aprende la contraseña (sin corrector ni sugerencias)',
      (tester) async {
        await abrirApp(
          tester,
          conEquipo: true,
          acceso: AccesoInicial.bloqueada,
        );

        final EditableText editable = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(campoContrasena),
            matching: find.byType(EditableText),
          ),
        );
        expect(editable.autocorrect, isFalse);
        expect(editable.enableSuggestions, isFalse);
        expect(editable.autofillHints, isNull);
      },
    );
  });

  group('olvidé mi contraseña', () {
    Future<void> abrirRecuperar(WidgetTester tester) async {
      await abrirApp(tester, conEquipo: true, acceso: AccesoInicial.bloqueada);
      await tester.tap(find.byKey(botonOlvide));
      await tester.pumpAndSettle();
    }

    testApp('con el código se elige otra contraseña y sale un código nuevo', (
      tester,
    ) async {
      await abrirRecuperar(tester);
      expect(find.text('Recupera tu cuenta'), findsOneWidget);

      await escribir(
        tester,
        campoCodigo,
        codigoDeRecuperacionDePrueba.toLowerCase(),
      );
      await escribir(tester, campoNueva, 'nueva-clave-9');
      await tocar(tester, botonRestablecer);

      // La sesión queda abierta, pero primero se muestra el código nuevo.
      expect(find.text('Guarda tu código de recuperación'), findsOneWidget);
      final String nuevo = leerCodigo(tester);
      expect(nuevo, isNot(codigoDeRecuperacionDePrueba));
      await tester.tap(find.byKey(const ValueKey<String>('codigo-guardado')));
      await tester.pumpAndSettle();
      await tocar(tester, const ValueKey<String>('codigo-continuar'));

      expect(find.byType(LiqNavBar), findsOneWidget);
    });

    testApp('un código con mala forma se marca y no gasta intentos', (
      tester,
    ) async {
      await abrirRecuperar(tester);

      await escribir(tester, campoCodigo, 'ABCD-EFGH');
      await escribir(tester, campoNueva, 'nueva-clave-9');
      await tester.tap(find.byKey(botonRestablecer));
      await tester.pumpAndSettle();

      expect(
        find.text('Revisa el código: son 16 letras y números.'),
        findsOneWidget,
      );
      expect(find.text('Recupera tu cuenta'), findsOneWidget);
      expect(find.byKey(mensajeRecuperar), findsNothing);
    });

    testApp('una contraseña nueva muy corta se marca', (tester) async {
      await abrirRecuperar(tester);

      await escribir(tester, campoCodigo, codigoDeRecuperacionDePrueba);
      await escribir(tester, campoNueva, '123');
      await tester.tap(find.byKey(botonRestablecer));
      await tester.pumpAndSettle();

      expect(find.text('Usa al menos 6 caracteres.'), findsOneWidget);
    });

    testApp('un código equivocado dice cuántos intentos quedan y se borra', (
      tester,
    ) async {
      await abrirRecuperar(tester);

      await escribir(tester, campoCodigo, 'ABCD-EFGH-JKLM-NPQR');
      await escribir(tester, campoNueva, 'nueva-clave-9');
      await tocar(tester, botonRestablecer);

      expect(
        find.text(
          'Ese código no es correcto. Te quedan 4 intentos antes de tener que '
          'esperar.',
        ),
        findsOneWidget,
      );
      final EditableText editable = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(campoCodigo),
          matching: find.byType(EditableText),
        ),
      );
      expect(editable.controller.text, isEmpty);
    });

    testApp('la flecha de la pantalla y la del sistema vuelven al bloqueo', (
      tester,
    ) async {
      await abrirRecuperar(tester);

      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Hola, $usuarioDePrueba'), findsOneWidget);

      await tester.tap(find.byKey(botonOlvide));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Hola, $usuarioDePrueba'), findsOneWidget);
    });
  });

  group('bloqueo automático y cubierta de privacidad', () {
    void ir(WidgetTester tester, AppLifecycleState estado) =>
        tester.binding.handleAppLifecycleStateChanged(estado);

    /// La app sale de pantalla (como al pasar a otra app) y vuelve [despues].
    Future<void> salirYVolver(
      WidgetTester tester,
      Duration despues,
      void Function(Duration) avanzar,
    ) async {
      ir(tester, AppLifecycleState.inactive);
      ir(tester, AppLifecycleState.hidden);
      ir(tester, AppLifecycleState.paused);
      await tester.pump();
      avanzar(despues);
      ir(tester, AppLifecycleState.hidden);
      ir(tester, AppLifecycleState.inactive);
      ir(tester, AppLifecycleState.resumed);
      await esperarDatos(tester);
    }

    testApp('al volver pasados 5 minutos (lo normal) la app se bloquea', (
      tester,
    ) async {
      DateTime hora = DateTime.utc(2026, 6, 1, 12);
      await abrirApp(tester, conEquipo: true, reloj: () => hora);
      expect(find.text('Aquí verás tu próximo juego'), findsOneWidget);

      await salirYVolver(
        tester,
        const Duration(minutes: 5),
        (Duration d) => hora = hora.add(d),
      );

      expect(find.text('Hola, $usuarioDePrueba'), findsOneWidget);
      expect(find.byType(LiqNavBar), findsNothing);
    });

    testApp('antes de ese tiempo la app sigue abierta', (tester) async {
      DateTime hora = DateTime.utc(2026, 6, 1, 12);
      await abrirApp(tester, conEquipo: true, reloj: () => hora);

      await salirYVolver(
        tester,
        const Duration(minutes: 4, seconds: 59),
        (Duration d) => hora = hora.add(d),
      );

      expect(find.text('Aquí verás tu próximo juego'), findsOneWidget);
      expect(find.text('Hola, $usuarioDePrueba'), findsNothing);
    });

    testApp('al desbloquear vuelve a la pantalla donde se estaba', (
      tester,
    ) async {
      DateTime hora = DateTime.utc(2026, 6, 1, 12);
      await abrirApp(tester, conEquipo: true, reloj: () => hora);
      await tester.tap(
        find.descendant(
          of: find.byType(LiqNavBar),
          matching: find.text('Stats'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sin estadísticas todavía'), findsOneWidget);

      await salirYVolver(
        tester,
        const Duration(minutes: 30),
        (Duration d) => hora = hora.add(d),
      );
      expect(find.text('Hola, $usuarioDePrueba'), findsOneWidget);
      await escribir(tester, campoContrasena, contrasenaDePrueba);
      await tocar(tester, botonEntrar);

      expect(find.text('Sin estadísticas todavía'), findsOneWidget);
    });

    testApp('al desbloquear vuelve también a una pantalla abierta encima de '
        'las pestañas', (tester) async {
      DateTime hora = DateTime.utc(2026, 6, 1, 12);
      await abrirApp(tester, conEquipo: true, reloj: () => hora);
      await tester.tap(find.byKey(const ValueKey<String>('abrir-ajustes')));
      await tester.pumpAndSettle();
      expect(find.text('Ajustes'), findsOneWidget);

      await salirYVolver(
        tester,
        const Duration(minutes: 30),
        (Duration d) => hora = hora.add(d),
      );
      expect(find.text('Hola, $usuarioDePrueba'), findsOneWidget);
      await escribir(tester, campoContrasena, contrasenaDePrueba);
      await tocar(tester, botonEntrar);

      // No en Inicio: en Ajustes, donde estaba.
      expect(find.text('Ajustes'), findsOneWidget);
      expect(find.text('Aquí verás tu próximo juego'), findsNothing);
    });

    testApp('solo "inactiva" (bajar las notificaciones) no bloquea nunca', (
      tester,
    ) async {
      DateTime hora = DateTime.utc(2026, 6, 1, 12);
      await abrirApp(tester, conEquipo: true, reloj: () => hora);

      ir(tester, AppLifecycleState.inactive);
      await tester.pump();
      hora = hora.add(const Duration(hours: 3));
      ir(tester, AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('Aquí verás tu próximo juego'), findsOneWidget);
    });

    testApp('con "Al salir" se bloquea apenas se vuelve', (tester) async {
      DateTime hora = DateTime.utc(2026, 6, 1, 12);
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        reloj: () => hora,
      );
      await tester.runAsync(
        () => RepositorioPreferenciaDrift(
          db,
          () => hora,
        ).guardar('ajustes.bloqueo_minutos', '0'),
      );
      await esperarDatos(tester);

      await salirYVolver(
        tester,
        const Duration(seconds: 1),
        (Duration d) => hora = hora.add(d),
      );

      expect(find.text('Hola, $usuarioDePrueba'), findsOneWidget);
    });

    testApp('un valor raro guardado no deja la app sin bloqueo', (
      tester,
    ) async {
      DateTime hora = DateTime.utc(2026, 6, 1, 12);
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        reloj: () => hora,
      );
      await tester.runAsync(
        () => RepositorioPreferenciaDrift(
          db,
          () => hora,
        ).guardar('ajustes.bloqueo_minutos', '99999'),
      );
      await esperarDatos(tester);

      await salirYVolver(
        tester,
        const Duration(minutes: 6),
        (Duration d) => hora = hora.add(d),
      );

      // 99999 no es una opción: vale la de siempre (5 minutos).
      expect(find.text('Hola, $usuarioDePrueba'), findsOneWidget);
    });

    testApp('la cubierta tapa la app al salir y se quita al volver', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);
      expect(find.byKey(cubierta), findsNothing);

      ir(tester, AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byKey(cubierta), findsOneWidget);
      expect(find.text('LineupIQ'), findsOneWidget);

      ir(tester, AppLifecycleState.resumed);
      await tester.pump();
      expect(find.byKey(cubierta), findsNothing);
    });

    testApp('sin cuenta todavía no hay nada que tapar', (tester) async {
      await abrirApp(tester, acceso: AccesoInicial.sinCuenta);

      ir(tester, AppLifecycleState.paused);
      await tester.pump();

      expect(find.byKey(cubierta), findsNothing);
    });

    testApp('con la cuenta ya bloqueada, salir y volver no la rompe', (
      tester,
    ) async {
      DateTime hora = DateTime.utc(2026, 6, 1, 12);
      await abrirApp(
        tester,
        conEquipo: true,
        acceso: AccesoInicial.bloqueada,
        reloj: () => hora,
      );

      await salirYVolver(
        tester,
        const Duration(hours: 1),
        (Duration d) => hora = hora.add(d),
      );

      expect(find.text('Hola, $usuarioDePrueba'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('crear cuenta: variantes y avisos', () {
    testApp('el aviso de modo local está a la vista antes de los campos', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      // El teléfono más chico que se prueba: el aviso no queda escondido.
      await abrirApp(
        tester,
        acceso: AccesoInicial.sinCuenta,
        tamano: const Size(360, 640),
      );

      expect(find.text(textoAviso), findsOneWidget);
      expect(
        tester.getRect(find.byKey(avisoModoLocal)).bottom,
        lessThan(640),
        reason: 'el aviso se ve sin desplazarse',
      );
      expect(find.bySemanticsLabel(textoAviso), findsOneWidget);
      handle.dispose();
    });

    testApp('el aviso va antes de los campos', (tester) async {
      await abrirApp(
        tester,
        acceso: AccesoInicial.sinCuenta,
        tamano: const Size(430, 932),
      );

      expect(
        tester.getTopLeft(find.byKey(avisoModoLocal)).dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const ValueKey<String>('usuario-cuenta')))
              .dy,
        ),
      );
    });

    testApp(
      'quien ya tenía equipo (versión sin contraseña) solo crea su cuenta',
      (tester) async {
        final BaseDeDatos db = await abrirApp(
          tester,
          conEquipo: true,
          acceso: AccesoInicial.sinCuenta,
        );

        expect(find.text('Protege tu equipo'), findsOneWidget);
        expect(find.text('Nombre del equipo'), findsNothing); // ya tiene uno
        expect(find.byType(TextField), findsNWidgets(2));
        await escribir(tester, const ValueKey<String>('usuario-cuenta'), 'Ana');
        await escribir(
          tester,
          const ValueKey<String>('contrasena-cuenta'),
          'clave-segura-1',
        );
        await tocar(tester, const ValueKey<String>('crear-cuenta'));

        expect(find.text('Guarda tu código de recuperación'), findsOneWidget);
        // Su equipo sigue ahí, sin duplicarse.
        expect(
          (await tester.runAsync(() => db.select(db.equipos).get()))!,
          hasLength(1),
        );
      },
    );

    testApp('un nombre de usuario muy largo o una contraseña corta se marcan', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(
        tester,
        acceso: AccesoInicial.sinCuenta,
      );

      await escribir(
        tester,
        const ValueKey<String>('usuario-cuenta'),
        'x' * 41,
      );
      await escribir(
        tester,
        const ValueKey<String>('contrasena-cuenta'),
        '123',
      );
      await escribir(tester, const ValueKey<String>('equipo-cuenta'), 'y' * 81);
      await tester.tap(find.byKey(const ValueKey<String>('crear-cuenta')));
      await tester.pumpAndSettle();

      expect(
        find.text('El nombre de usuario puede tener hasta 40 caracteres.'),
        findsOneWidget,
      );
      expect(find.text('Usa al menos 6 caracteres.'), findsOneWidget);
      expect(
        find.text('El nombre puede tener hasta 80 caracteres.'),
        findsOneWidget,
      );
      expect(
        await tester.runAsync(() => db.select(db.preferencias).get()),
        isEmpty,
      );
    });

    testApp('Enter en el nombre del equipo también crea la cuenta', (
      tester,
    ) async {
      await abrirApp(tester, acceso: AccesoInicial.sinCuenta);

      await escribir(tester, const ValueKey<String>('usuario-cuenta'), 'Ana');
      await escribir(
        tester,
        const ValueKey<String>('contrasena-cuenta'),
        'clave-segura-1',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('equipo-cuenta')),
        'Halcones de Ejemplo',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await esperarDatos(tester);

      expect(find.text('Guarda tu código de recuperación'), findsOneWidget);
    });
  });

  group('accesibilidad del acceso', () {
    Future<void> comprobarGuias(WidgetTester tester) async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(tester.takeException(), isNull);
    }

    for (final Size tamano in tamanos) {
      final String t = '${tamano.width.toInt()}×${tamano.height.toInt()}';

      testApp('bloqueo: áreas táctiles y etiquetas ($t)', (tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await abrirApp(
          tester,
          conEquipo: true,
          acceso: AccesoInicial.bloqueada,
          tamano: tamano,
        );

        await comprobarGuias(tester);
        handle.dispose();
      });

      testApp('recuperar: áreas táctiles y etiquetas ($t)', (tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await abrirApp(
          tester,
          conEquipo: true,
          acceso: AccesoInicial.bloqueada,
          tamano: tamano,
        );
        await tester.tap(find.byKey(botonOlvide));
        await tester.pumpAndSettle();

        await comprobarGuias(tester);
        handle.dispose();
      });

      testApp('crear cuenta y equipo: áreas táctiles y etiquetas ($t)', (
        tester,
      ) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await abrirApp(tester, acceso: AccesoInicial.sinCuenta, tamano: tamano);

        await comprobarGuias(tester);
        handle.dispose();
      });

      testApp('código de recuperación: áreas táctiles y etiquetas ($t)', (
        tester,
      ) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await abrirApp(tester, acceso: AccesoInicial.sinCuenta, tamano: tamano);
        await escribir(tester, const ValueKey<String>('usuario-cuenta'), 'Ana');
        await escribir(
          tester,
          const ValueKey<String>('contrasena-cuenta'),
          'clave-segura-1',
        );
        await escribir(
          tester,
          const ValueKey<String>('equipo-cuenta'),
          'Halcones de Ejemplo',
        );
        await tocar(tester, const ValueKey<String>('crear-cuenta'));
        expect(find.text('Guarda tu código de recuperación'), findsOneWidget);

        await comprobarGuias(tester);
        handle.dispose();
      });
    }

    testApp('el código se lee letra por letra para el lector de pantalla', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await abrirApp(tester, acceso: AccesoInicial.sinCuenta);
      await escribir(tester, const ValueKey<String>('usuario-cuenta'), 'Ana');
      await escribir(
        tester,
        const ValueKey<String>('contrasena-cuenta'),
        'clave-segura-1',
      );
      await escribir(
        tester,
        const ValueKey<String>('equipo-cuenta'),
        'Halcones de Ejemplo',
      );
      await tocar(tester, const ValueKey<String>('crear-cuenta'));

      final String codigo = leerCodigo(tester);
      final String leido = codigo
          .split('-')
          .map((String g) => g.split('').join(' '))
          .join(', ');
      expect(find.bySemanticsLabel('Tu código: $leido'), findsOneWidget);
      handle.dispose();
    });

    testApp('nada se desborda con texto al 200 % y con errores visibles', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await abrirApp(
        tester,
        conEquipo: true,
        acceso: AccesoInicial.bloqueada,
        tamano: const Size(360, 640),
      );

      await tester.tap(find.byKey(botonEntrar));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await equivocarse(tester);
      expect(tester.takeException(), isNull);
    });
  });

  testApp('sin la cuenta el contenedor de pruebas arranca limpio', (
    tester,
  ) async {
    // Salvaguarda de la infraestructura: dos pruebas seguidas no comparten la
    // cuenta (cada `abrirApp` crea la suya).
    await abrirApp(tester, acceso: AccesoInicial.sinCuenta);
    final ProviderContainer c = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    expect(
      c.read(autenticacionRepositorioProvider),
      same(autenticacionDePrueba),
    );
  });

  group('entrar con el PIN del teléfono', () {
    const ValueKey<String> botonPin = ValueKey<String>('entrar-con-pin');

    testApp('con la entrada rápida activada, el botón abre la app', (
      tester,
    ) async {
      await abrirApp(
        tester,
        conEquipo: true,
        acceso: AccesoInicial.bloqueada,
        conEntradaRapida: true,
      );
      expect(find.byKey(botonPin), findsOneWidget);

      await tocar(tester, botonPin);

      expect(find.byType(LiqNavBar), findsOneWidget);
      expect(llaveRapidaDePrueba.lecturas, 1);
    });

    testApp('si se cancela el PIN se sigue en el bloqueo', (tester) async {
      await abrirApp(
        tester,
        conEquipo: true,
        acceso: AccesoInicial.bloqueada,
        conEntradaRapida: true,
      );
      llaveRapidaDePrueba.cancelar = true;

      await tocar(tester, botonPin);

      expect(find.byKey(campoContrasena), findsOneWidget);
      expect(find.byKey(mensajeBloqueo), findsNothing);
      expect(find.byType(LiqNavBar), findsNothing);
    });

    testApp('si la llave se perdió avisa y deja entrar con la contraseña', (
      tester,
    ) async {
      await abrirApp(
        tester,
        conEquipo: true,
        acceso: AccesoInicial.bloqueada,
        conEntradaRapida: true,
      );
      llaveRapidaDePrueba.guardada = null;

      await tocar(tester, botonPin);
      await esperarDatos(tester); // apagarla escribe en la base

      expect(
        find.textContaining('No pudimos abrir con el PIN del teléfono'),
        findsOneWidget,
      );
      expect(find.byKey(botonPin), findsNothing); // se apagó sola
      await escribir(tester, campoContrasena, contrasenaDePrueba);
      await tocar(tester, botonEntrar);
      expect(find.byType(LiqNavBar), findsOneWidget);
    });

    testApp('sin activarla no hay botón del PIN', (tester) async {
      await abrirApp(tester, conEquipo: true, acceso: AccesoInicial.bloqueada);

      expect(find.byKey(botonPin), findsNothing);
    });
  });
}
