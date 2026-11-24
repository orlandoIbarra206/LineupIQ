import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/design_system/design_system.dart';

Widget host(Widget child) => MaterialApp(
  theme: buildLiqTheme(),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('LiqButton llama onPressed y respeta el área táctil de 48 dp', (
    tester,
  ) async {
    int taps = 0;
    await tester.pumpWidget(
      host(LiqButton.primary(label: 'Guardar juego', onPressed: () => taps++)),
    );

    final Size size = tester.getSize(find.byType(LiqButton));
    expect(size.height, greaterThanOrEqualTo(48));

    await tester.tap(find.text('Guardar juego'));
    expect(taps, 1);
  });

  testWidgets('LiqButton deshabilitado no responde', (tester) async {
    await tester.pumpWidget(
      host(const LiqButton.primary(label: 'Guardar juego', onPressed: null)),
    );
    await tester.tap(find.text('Guardar juego'), warnIfMissed: false);
    // Sin excepción y sin callback: el botón está deshabilitado.
    final SemanticsHandle handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.byType(LiqButton)),
      matchesSemantics(
        label: 'Guardar juego',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
      ),
    );
    handle.dispose();
  });

  testWidgets('LiqSegmentedControl informa el índice tocado', (tester) async {
    int selected = 0;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return LiqSegmentedControl(
              options: const <String>['Temporada', 'Amistosos'],
              selectedIndex: selected,
              onChanged: (int i) => setState(() => selected = i),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Amistosos'));
    await tester.pump();
    expect(selected, 1);
  });

  testWidgets('LiqDiamond describe los corredores para el lector de pantalla', (
    tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();

    await tester.pumpWidget(
      host(const LiqDiamond(occupied: <LiqBase>{LiqBase.first, LiqBase.third})),
    );
    expect(
      find.bySemanticsLabel('Corredores en primera y tercera'),
      findsOneWidget,
    );

    await tester.pumpWidget(host(const LiqDiamond(occupied: <LiqBase>{})));
    expect(find.bySemanticsLabel('Bases vacías'), findsOneWidget);

    handle.dispose();
  });

  testWidgets('LiqDiamond editable: tocar una base avisa cuál', (tester) async {
    LiqBase? tapped;
    await tester.pumpWidget(
      host(
        LiqDiamond(
          occupied: const <LiqBase>{},
          onBaseTap: (LiqBase b) => tapped = b,
        ),
      ),
    );
    final Finder second = find.bySemanticsLabel('Base segunda, vacía');
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pump();
    await tester.tap(second);
    expect(tapped, LiqBase.second);
    handle.dispose();
  });

  testWidgets('LiqOutsIndicator expone el número de outs', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pumpWidget(host(const LiqOutsIndicator(outs: 2)));
    expect(
      tester.getSemantics(find.byType(LiqOutsIndicator)),
      matchesSemantics(label: 'Outs', value: '2 de 3'),
    );
    handle.dispose();
  });

  testWidgets('LiqLineChart no dibuja con menos de dos valores', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const LiqLineChart(
          values: <double>[.300],
          semanticLabel: 'Sin tendencia',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('liqInitials toma la inicial de las dos primeras palabras', () {
    expect(liqInitials('Ana Ramírez'), 'AR');
    expect(liqInitials('  luis  '), 'L');
    expect(liqInitials(''), '?');
  });
}
