import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/design_system/design_system.dart';

Widget app(Widget hijo) => MaterialApp(
  theme: buildLiqTheme(),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: hijo),
  ),
);

LiqCampoContrasena campo(TextEditingController c, {String? ayuda}) =>
    LiqCampoContrasena(
      label: 'Contraseña',
      controller: c,
      etiquetaMostrar: 'Mostrar contraseña',
      etiquetaOcultar: 'Ocultar contraseña',
      ayuda: ayuda,
    );

EditableText editable(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText));

void main() {
  testWidgets('empieza oculta y el ojo la muestra y la vuelve a ocultar', (
    tester,
  ) async {
    final TextEditingController c = TextEditingController(text: 'secreto');
    addTearDown(c.dispose);
    await tester.pumpWidget(app(campo(c)));

    expect(editable(tester).obscureText, isTrue);

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    expect(editable(tester).obscureText, isFalse);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();
    expect(editable(tester).obscureText, isTrue);
  });

  testWidgets('el teclado no aprende lo que se escribe', (tester) async {
    final TextEditingController c = TextEditingController();
    addTearDown(c.dispose);
    await tester.pumpWidget(app(campo(c)));

    final EditableText e = editable(tester);
    expect(e.autocorrect, isFalse);
    expect(e.enableSuggestions, isFalse);
    expect(e.keyboardType, TextInputType.visiblePassword);
    expect(e.autofillHints, isNull); // el sistema no ofrece guardarla
  });

  testWidgets('el botón del ojo se anuncia según el estado', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    final TextEditingController c = TextEditingController();
    addTearDown(c.dispose);
    await tester.pumpWidget(app(campo(c)));

    expect(find.bySemanticsLabel('Mostrar contraseña'), findsOneWidget);
    expect(find.bySemanticsLabel('Ocultar contraseña'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Mostrar contraseña'));
    await tester.pump();
    expect(find.bySemanticsLabel('Ocultar contraseña'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('el ojo mide al menos 48 dp y pasa las guías de accesibilidad', (
    tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    final TextEditingController c = TextEditingController();
    addTearDown(c.dispose);
    await tester.pumpWidget(app(campo(c, ayuda: 'Mínimo 6 caracteres.')));

    final Size ojo = tester.getSize(find.byType(LiqPressable));
    expect(ojo.width, greaterThanOrEqualTo(48));
    expect(ojo.height, greaterThanOrEqualTo(48));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(find.text('Mínimo 6 caracteres.'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('conserva el texto al cambiar de visible a oculta', (
    tester,
  ) async {
    final TextEditingController c = TextEditingController();
    addTearDown(c.dispose);
    await tester.pumpWidget(app(campo(c)));

    await tester.enterText(find.byType(TextFormField), 'abc123');
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();

    expect(c.text, 'abc123');
  });
}
