import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/design_system/design_system.dart';

Widget host(Widget child) => MaterialApp(
  theme: buildLiqTheme(),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: child),
  ),
);

LiqResultOption opcion(String codigo, {bool enabled = true}) =>
    LiqResultOption(label: codigo, semanticLabel: codigo, enabled: enabled);

void main() {
  testWidgets('una opción deshabilitada no responde y las demás sí', (
    tester,
  ) async {
    final List<int> tocadas = <int>[];
    await tester.pumpWidget(
      host(
        LiqResultGrid(
          options: <LiqResultOption>[
            opcion('1B'),
            opcion('SF', enabled: false),
            opcion('FC'),
          ],
          onSelected: tocadas.add,
        ),
      ),
    );

    await tester.tap(find.text('1B'));
    await tester.tap(find.text('SF'), warnIfMissed: false);
    await tester.tap(find.text('FC'));

    expect(tocadas, <int>[0, 2]);
  });

  testWidgets('con enabled en falso toda la cuadrícula queda apagada', (
    tester,
  ) async {
    final List<int> tocadas = <int>[];
    await tester.pumpWidget(
      host(
        LiqResultGrid(
          options: <LiqResultOption>[opcion('1B'), opcion('2B')],
          enabled: false,
          onSelected: tocadas.add,
        ),
      ),
    );

    await tester.tap(find.text('1B'), warnIfMissed: false);
    expect(tocadas, isEmpty);
  });

  testWidgets('una última fila incompleta reparte todo el ancho', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        LiqResultGrid(
          options: <LiqResultOption>[
            for (final String c in <String>[
              'a',
              'b',
              'c',
              'd',
              'e',
              'f',
              'g',
              'h',
              'i',
              'j',
              'k',
            ])
              opcion(c),
          ],
          onSelected: (_) {},
        ),
      ),
    );

    final Rect primera = tester.getRect(
      find.widgetWithText(LiqResultButton, 'a'),
    );
    final Rect novena = tester.getRect(
      find.widgetWithText(LiqResultButton, 'i'),
    );
    final Rect ultima = tester.getRect(
      find.widgetWithText(LiqResultButton, 'k'),
    );

    // Tres filas: 4 + 4 + 3. La última se alinea con los bordes de la primera.
    expect(novena.left, primera.left);
    expect(
      ultima.right,
      closeTo(
        tester.getRect(find.widgetWithText(LiqResultButton, 'd')).right,
        0.01,
      ),
    );
    // Con tres botones en vez de cuatro, cada uno es más ancho.
    expect(novena.width, greaterThan(primera.width));
    expect(ultima.top, greaterThan(primera.top));
    expect(tester.takeException(), isNull);
  });
}
