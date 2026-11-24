import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/design_system/design_system.dart';
import 'package:lineupiq/design_system/gallery/component_gallery.dart';

Widget galeria() =>
    MaterialApp(theme: buildLiqTheme(), home: const ComponentGallery());

void main() {
  // Teléfono pequeño, mediano y grande: "al menos tres tamaños".
  const List<Size> sizes = <Size>[
    Size(360, 640),
    Size(390, 844),
    Size(430, 932),
  ];

  for (final Size size in sizes) {
    testWidgets('galería: áreas táctiles y etiquetas (${size.width.toInt()}×'
        '${size.height.toInt()})', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(galeria());
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(tester.takeException(), isNull);
      handle.dispose();
    });
  }

  testWidgets('galería: sin desbordes con texto al 200 %', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(galeria());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
