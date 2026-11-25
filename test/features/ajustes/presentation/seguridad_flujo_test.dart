import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/design_system/design_system.dart';

import '../../../support/app_de_pruebas.dart';

const ValueKey<String> abrirAjustes = ValueKey<String>('abrir-ajustes');
const ValueKey<String> filaSeguridad = ValueKey<String>('ajustes-seguridad');
const ValueKey<String> campoActual = ValueKey<String>('contrasena-actual');
const ValueKey<String> campoNueva = ValueKey<String>('contrasena-nueva');
const ValueKey<String> botonCambiar = ValueKey<String>('cambiar-contrasena');
const ValueKey<String> campoParaCodigo = ValueKey<String>('contrasena-codigo');
const ValueKey<String> botonCodigo = ValueKey<String>('nuevo-codigo');
const ValueKey<String> mensajeCambio = ValueKey<String>('mensaje-cambio');
const ValueKey<String> mensajeCodigo = ValueKey<String>('mensaje-codigo');

Future<void> abrirSeguridad(WidgetTester tester) async {
  await tester.tap(find.byKey(abrirAjustes));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(filaSeguridad));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(filaSeguridad));
  await tester.pumpAndSettle();
}

Future<void> escribir(WidgetTester tester, Key campo, String texto) async {
  final Finder f = find.byKey(campo);
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      f,
      100,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(f);
  await tester.enterText(f, texto);
  await tester.pump();
}

Future<void> tocar(WidgetTester tester, Key clave) async {
  final Finder f = find.byKey(clave);
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      f,
      100,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await esperarDatos(tester);
}

bool vacio(WidgetTester tester, Key campo) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.byKey(campo),
        matching: find.byType(EditableText),
      ),
    )
    .controller
    .text
    .isEmpty;

void main() {
  group('abrir Seguridad', () {
    testApp('desde Ajustes, con la flecha para volver', (tester) async {
      await abrirApp(tester, conEquipo: true);

      await abrirSeguridad(tester);

      expect(find.text('Seguridad'), findsWidgets);
      expect(find.text('CAMBIAR CONTRASEÑA'), findsOneWidget);
      expect(find.byKey(botonCambiar), findsOneWidget);
      expect(find.byType(LiqNavBar), findsNothing);
      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();
      // De vuelta en Ajustes (la fila de Seguridad está ahí).
      expect(find.byKey(filaSeguridad), findsOneWidget);
      expect(find.text('CAMBIAR CONTRASEÑA'), findsNothing);
    });
  });

  group('cambiar la contraseña', () {
    testApp(
      'con la actual correcta se cambia, se limpian los campos y se avisa',
      (tester) async {
        await abrirApp(tester, conEquipo: true);
        await abrirSeguridad(tester);

        await escribir(tester, campoActual, contrasenaDePrueba);
        await escribir(tester, campoNueva, 'clave-nueva-77');
        await tocar(tester, botonCambiar);

        expect(find.text('Contraseña cambiada.'), findsOneWidget);
        expect(vacio(tester, campoActual), isTrue);
        expect(vacio(tester, campoNueva), isTrue);

        // La vieja ya no sirve; la nueva abre la app.
        // Sin `await`: esperar un Future del repositorio dentro de la prueba se
        // queda esperando un microtarea que el reloj falso no suelta.
        unawaited(autenticacionDePrueba.cerrarSesion());
        await esperarDatos(tester);
        expect(find.text('Hola, $usuarioDePrueba'), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey<String>('contrasena-bloqueo')),
          contrasenaDePrueba,
        );
        await tester.tap(find.byKey(const ValueKey<String>('entrar')));
        await esperarDatos(tester);
        expect(find.byType(LiqNavBar), findsNothing);
        await tester.enterText(
          find.byKey(const ValueKey<String>('contrasena-bloqueo')),
          'clave-nueva-77',
        );
        await tester.tap(find.byKey(const ValueKey<String>('entrar')));
        await esperarDatos(tester);
        // Abierta de nuevo, y de vuelta en la pantalla donde se estaba.
        expect(find.text('Hola, $usuarioDePrueba'), findsNothing);
        expect(find.text('CAMBIAR CONTRASEÑA'), findsOneWidget);
      },
    );

    testApp('con la actual incorrecta no cambia nada y dice cuántos intentos '
        'quedan', (tester) async {
      await abrirApp(tester, conEquipo: true);
      await abrirSeguridad(tester);

      await escribir(tester, campoActual, 'no-es-esta');
      await escribir(tester, campoNueva, 'clave-nueva-77');
      await tocar(tester, botonCambiar);

      expect(
        find.text(
          'Contraseña incorrecta. Te quedan 4 intentos antes de tener que '
          'esperar.',
        ),
        findsOneWidget,
      );
      expect(find.text('Contraseña cambiada.'), findsNothing);
      // La contraseña actual mal escrita no se queda en el campo.
      expect(vacio(tester, campoActual), isTrue);
    });

    testApp('una contraseña nueva corta o vacía se marca sin gastar intentos', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);
      await abrirSeguridad(tester);

      await tocar(tester, botonCambiar);
      expect(find.text('Escribe una contraseña.'), findsWidgets);

      await escribir(tester, campoActual, contrasenaDePrueba);
      await escribir(tester, campoNueva, '123');
      await tocar(tester, botonCambiar);

      expect(find.text('Usa al menos 6 caracteres.'), findsOneWidget);
      expect(find.byKey(mensajeCambio), findsNothing);
    });

    testApp('quien encuentra el teléfono abierto no puede cambiarla sin la '
        'actual', (tester) async {
      await abrirApp(tester, conEquipo: true);
      await abrirSeguridad(tester);

      await escribir(tester, campoNueva, 'clave-nueva-77');
      await tocar(tester, botonCambiar);

      // Sin la actual ni siquiera se intenta.
      expect(find.text('Escribe una contraseña.'), findsOneWidget);
      expect(find.text('Contraseña cambiada.'), findsNothing);
    });
  });

  group('código de recuperación nuevo', () {
    testApp('con la contraseña da un código distinto y vuelve a Seguridad', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);
      await abrirSeguridad(tester);

      await escribir(tester, campoParaCodigo, contrasenaDePrueba);
      await tocar(tester, botonCodigo);

      expect(find.text('Guarda tu código de recuperación'), findsOneWidget);
      final String nuevo = <String>[
        for (int i = 0; i < 4; i++)
          tester
              .widget<Text>(find.byKey(ValueKey<String>('codigo-grupo-$i')))
              .data!,
      ].join('-');
      expect(nuevo, isNot(codigoDeRecuperacionDePrueba));

      await tester.tap(find.byKey(const ValueKey<String>('codigo-guardado')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('codigo-continuar')));
      await esperarDatos(tester);

      // Vuelve a donde estaba: la pantalla de Seguridad.
      expect(find.text('CAMBIAR CONTRASEÑA'), findsOneWidget);
      expect(find.text('Guarda tu código de recuperación'), findsNothing);
    });

    testApp('con la contraseña incorrecta no hay código y se dice por qué', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);
      await abrirSeguridad(tester);

      await escribir(tester, campoParaCodigo, 'no-es-esta');
      await tocar(tester, botonCodigo);

      expect(find.text('Guarda tu código de recuperación'), findsNothing);
      expect(find.byKey(mensajeCodigo), findsOneWidget);
      expect(
        find.text(
          'Contraseña incorrecta. Te quedan 4 intentos antes de tener que '
          'esperar.',
        ),
        findsOneWidget,
      );
      expect(vacio(tester, campoParaCodigo), isTrue);
    });

    testApp('sin escribir la contraseña pide escribirla', (tester) async {
      await abrirApp(tester, conEquipo: true);
      await abrirSeguridad(tester);

      await tocar(tester, botonCodigo);

      expect(find.text('Escribe una contraseña.'), findsOneWidget);
      expect(find.text('Guarda tu código de recuperación'), findsNothing);
    });
  });

  group('accesibilidad de Seguridad', () {
    const List<Size> tamanos = <Size>[
      Size(360, 640),
      Size(390, 844),
      Size(430, 932),
    ];

    for (final Size tamano in tamanos) {
      final String t = '${tamano.width.toInt()}×${tamano.height.toInt()}';

      testApp('áreas táctiles y etiquetas ($t)', (tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await abrirApp(tester, conEquipo: true, tamano: tamano);
        await abrirSeguridad(tester);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        expect(tester.takeException(), isNull);
        handle.dispose();
      });
    }

    testApp('no se desborda con texto al 200 % y con errores visibles', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await abrirApp(tester, conEquipo: true, tamano: const Size(360, 640));
      await abrirSeguridad(tester);

      await tocar(tester, botonCambiar);
      await tocar(tester, botonCodigo);

      expect(tester.takeException(), isNull);
    });
  });

  group('entrada rápida', () {
    const ValueKey<String> campoRapida = ValueKey<String>('contrasena-rapida');
    const ValueKey<String> botonActivar = ValueKey<String>('activar-rapida');
    const ValueKey<String> botonDesactivar = ValueKey<String>(
      'desactivar-rapida',
    );
    const ValueKey<String> mensajeRapida = ValueKey<String>('mensaje-rapida');

    testApp('se activa con la contraseña y se desactiva', (tester) async {
      await abrirApp(tester, conEquipo: true);
      await abrirSeguridad(tester);

      await escribir(tester, campoRapida, contrasenaDePrueba);
      await tocar(tester, botonActivar);

      expect(llaveRapidaDePrueba.guardada, isNotNull);
      expect(find.textContaining('Activada.'), findsOneWidget);
      expect(find.byKey(campoRapida), findsNothing);

      await tocar(tester, botonDesactivar);

      expect(llaveRapidaDePrueba.guardada, isNull);
      expect(find.byKey(campoRapida), findsOneWidget);
    });

    testApp('con una contraseña equivocada no se activa', (tester) async {
      await abrirApp(tester, conEquipo: true);
      await abrirSeguridad(tester);

      await escribir(tester, campoRapida, 'mala-clave');
      await tocar(tester, botonActivar);

      expect(llaveRapidaDePrueba.guardada, isNull);
      expect(
        find.descendant(
          of: find.byKey(mensajeRapida),
          matching: find.textContaining('Contraseña incorrecta'),
        ),
        findsNothing,
      );
      expect(find.textContaining('Contraseña incorrecta'), findsOneWidget);
    });

    testApp('un teléfono sin bloqueo de pantalla lo explica', (tester) async {
      await abrirApp(tester, conEquipo: true);
      llaveRapidaDePrueba.noDisponible = true;
      await abrirSeguridad(tester);

      await escribir(tester, campoRapida, contrasenaDePrueba);
      await tocar(tester, botonActivar);

      expect(
        find.textContaining('Este teléfono no puede protegerla'),
        findsOneWidget,
      );
      expect(llaveRapidaDePrueba.guardada, isNull);
    });
  });
}
