import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/app/lineup_app.dart';

void main() {
  testWidgets('la app arranca y muestra la galería en debug', (tester) async {
    await tester.pumpWidget(const LineupIqApp());
    await tester.pump();

    expect(find.text('Sistema de diseño'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing); // sin chrome de Material
  });
}
