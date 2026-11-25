import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/design_system/design_system.dart';

Widget app(Widget hijo) => MaterialApp(
  theme: buildLiqTheme(),
  home: Scaffold(body: Center(child: hijo)),
);

/// Cuenta cuántas veces el sistema pidió vibrar mientras dura la prueba.
List<String> vibraciones(WidgetTester tester) {
  final List<String> llamadas = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (MethodCall llamada) async {
      if (llamada.method == 'HapticFeedback.vibrate') {
        llamadas.add('${llamada.arguments}');
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return llamadas;
}

Widget boton({required bool haptic}) => LiqPressable(
  semanticLabel: 'Tocar',
  haptic: haptic,
  onPressed: () {},
  child: const SizedBox(width: 80, height: 48),
);

void main() {
  group('LiqHaptica', () {
    testWidgets('sin ámbito la vibración está encendida', (tester) async {
      final List<String> llamadas = vibraciones(tester);
      await tester.pumpWidget(app(boton(haptic: true)));

      await tester.tap(find.byType(LiqPressable));

      expect(llamadas, hasLength(1));
    });

    testWidgets('encendida vibra al tocar un control que la pide', (
      tester,
    ) async {
      final List<String> llamadas = vibraciones(tester);
      await tester.pumpWidget(
        app(LiqHaptica(activa: true, child: boton(haptic: true))),
      );

      await tester.tap(find.byType(LiqPressable));

      expect(llamadas, <String>['HapticFeedbackType.selectionClick']);
    });

    testWidgets('apagada no vibra, y el toque sigue funcionando', (
      tester,
    ) async {
      final List<String> llamadas = vibraciones(tester);
      int toques = 0;
      await tester.pumpWidget(
        app(
          LiqHaptica(
            activa: false,
            child: LiqPressable(
              haptic: true,
              onPressed: () => toques++,
              child: const SizedBox(width: 80, height: 48),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(LiqPressable));

      expect(llamadas, isEmpty);
      expect(toques, 1);
    });

    testWidgets('un control que no la pide nunca vibra', (tester) async {
      final List<String> llamadas = vibraciones(tester);
      await tester.pumpWidget(
        app(LiqHaptica(activa: true, child: boton(haptic: false))),
      );

      await tester.tap(find.byType(LiqPressable));

      expect(llamadas, isEmpty);
    });

    testWidgets('cambiar el ámbito se nota en el siguiente toque', (
      tester,
    ) async {
      final List<String> llamadas = vibraciones(tester);
      Widget conActiva(bool activa) =>
          app(LiqHaptica(activa: activa, child: boton(haptic: true)));

      await tester.pumpWidget(conActiva(true));
      await tester.tap(find.byType(LiqPressable));
      await tester.pumpWidget(conActiva(false));
      await tester.tap(find.byType(LiqPressable));
      await tester.pumpWidget(conActiva(true));
      await tester.tap(find.byType(LiqPressable));

      expect(llamadas, hasLength(2));
    });
  });

  group('LiqFilaInterruptor', () {
    testWidgets('tocar la fila pide el valor contrario', (tester) async {
      final List<bool> cambios = <bool>[];
      await tester.pumpWidget(
        app(
          LiqFilaInterruptor(
            titulo: 'Vibración',
            descripcion: 'Una vibración leve',
            valor: true,
            onChanged: cambios.add,
          ),
        ),
      );

      await tester.tap(find.text('Vibración'));
      await tester.tap(find.text('Una vibración leve'));

      expect(cambios, <bool>[false, false]);
    });

    testWidgets('mide al menos 56 dp de alto y 48 de ancho tocable', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          LiqFilaInterruptor(
            titulo: 'Vibración',
            valor: false,
            onChanged: (_) {},
          ),
        ),
      );

      final Size tamano = tester.getSize(find.byType(LiqFilaInterruptor));
      expect(tamano.height, greaterThanOrEqualTo(56));
      expect(tamano.width, greaterThanOrEqualTo(48));
    });

    testWidgets('se anuncia como interruptor con su estado y su explicación', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      Widget fila(bool valor) => app(
        LiqFilaInterruptor(
          titulo: 'Vibración',
          descripcion: 'Una vibración leve',
          valor: valor,
          onChanged: (_) {},
        ),
      );

      await tester.pumpWidget(fila(true));
      expect(
        tester.getSemantics(find.byType(LiqFilaInterruptor)),
        matchesSemantics(
          label: 'Vibración. Una vibración leve',
          hasToggledState: true,
          isToggled: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );

      await tester.pumpWidget(fila(false));
      expect(
        tester.getSemantics(find.byType(LiqFilaInterruptor)),
        matchesSemantics(
          label: 'Vibración. Una vibración leve',
          hasToggledState: true,
          isToggled: false,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('pasa las guías de área táctil y etiqueta', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          LiqFilaInterruptor(
            titulo: 'Vibración',
            descripcion: 'Una vibración leve',
            valor: true,
            onChanged: (_) {},
          ),
        ),
      );

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });
}
