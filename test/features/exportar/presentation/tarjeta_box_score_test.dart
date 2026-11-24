import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/errors/falla.dart';
import 'package:lineupiq/core/l10n/l10n.dart';
import 'package:lineupiq/design_system/design_system.dart';
import 'package:lineupiq/features/exportar/presentation/tarjeta_box_score.dart';
import 'package:lineupiq/features/juegos/domain/box_score.dart';

import '../../../support/box_score_de_ejemplo.dart';
import '../../../support/servicios_falsos.dart';

/// Ancho y alto (en píxeles) que declara un PNG en su cabecera IHDR.
(int, int) dimensionesPng(Uint8List png) {
  final ByteData datos = ByteData.sublistView(png);
  return (datos.getUint32(16), datos.getUint32(20));
}

Widget tarjeta(DatosBoxScore datos, GlobalKey clave) => MaterialApp(
  theme: buildLiqTheme(),
  locale: const Locale('es', 'MX'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SingleChildScrollView(
      child: Center(
        child: RepaintBoundary(
          key: clave,
          child: TarjetaBoxScore(datos: datos, textos: textosDeEjemplo(datos)),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('la tarjeta se convierte en un PNG de verdad', (tester) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final DatosBoxScore datos = datosDeEjemplo();
    final GlobalKey clave = GlobalKey();
    await tester.pumpWidget(tarjeta(datos, clave));

    final Uint8List png = (await tester.runAsync(
      () => capturarPng(clave, pixelRatio: 2),
    ))!;

    expect(png.sublist(0, 8), firmaPng);
    final (int ancho, int alto) = dimensionesPng(png);
    final Size tamano = tester.getSize(find.byType(TarjetaBoxScore));
    expect(ancho, (tamano.width * 2).round());
    expect(alto, (tamano.height * 2).round());
    expect(ancho, (TarjetaBoxScore.anchoPara(datos) * 2).round());
    expect(tester.takeException(), isNull);
  });

  testWidgets('la imagen sale con el fondo oscuro de la app', (tester) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final GlobalKey clave = GlobalKey();
    await tester.pumpWidget(tarjeta(datosDeEjemplo(), clave));
    final Color fondo = tester
        .element(find.byType(TarjetaBoxScore))
        .liq
        .colors
        .background;

    final Color? esquina = await tester.runAsync(() async {
      final Uint8List png = await capturarPng(clave, pixelRatio: 1);
      final ui.Codec codec = await ui.instantiateImageCodec(png);
      final ui.FrameInfo cuadro = await codec.getNextFrame();
      final ByteData rgba = (await cuadro.image.toByteData())!;
      // Primer píxel (esquina superior izquierda): R, G, B, A.
      final Color pixel = Color.fromARGB(
        rgba.getUint8(3),
        rgba.getUint8(0),
        rgba.getUint8(1),
        rgba.getUint8(2),
      );
      cuadro.image.dispose();
      codec.dispose();
      return pixel;
    });

    expect(esquina, fondo);
  });

  testWidgets('el tamaño de texto del teléfono no cambia la imagen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final DatosBoxScore datos = datosDeEjemplo();

    await tester.pumpWidget(tarjeta(datos, GlobalKey()));
    final Size normal = tester.getSize(find.byType(TarjetaBoxScore));

    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(tarjeta(datos, GlobalKey()));
    await tester.pump();
    final Size grande = tester.getSize(find.byType(TarjetaBoxScore));

    expect(grande, normal);
    expect(tester.takeException(), isNull);
  });

  testWidgets('con 9 entradas la tarjeta se ensancha en vez de cortar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(700, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final DatosBoxScore siete = datosDeEjemplo();
    final DatosBoxScore nueve = datosDeEjemplo(entradasProgramadas: 9);

    // Con 7 entradas manda la tabla del box score: nombres + 6 columnas.
    expect(TarjetaBoxScore.anchoPara(siete), greaterThanOrEqualTo(380));
    expect(
      TarjetaBoxScore.anchoPara(nueve),
      greaterThan(TarjetaBoxScore.anchoPara(siete)),
    );

    await tester.pumpWidget(tarjeta(nueve, GlobalKey()));
    expect(
      tester.getSize(find.byType(TarjetaBoxScore)).width,
      TarjetaBoxScore.anchoPara(nueve),
    );
    // Si las tablas no cupieran, Flutter lanzaría un desbordamiento.
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin turnos la tarjeta lo dice en vez de una tabla vacía', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      tarjeta(datosDeEjemplo(conTurnos: false), GlobalKey()),
    );

    expect(find.text('Todavía no hay turnos anotados.'), findsOneWidget);
    expect(find.text('Totales'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la tarjeta lleva el marcador, el resultado y la marca', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(tarjeta(datosDeEjemplo(), GlobalKey()));

    expect(find.text('LINEUPIQ'), findsOneWidget);
    expect(find.text('Ganado'), findsOneWidget);
    expect(find.text('HALCONES DE EJEMPLO'), findsOneWidget);
    expect(find.text('CUERVOS'), findsOneWidget);
    expect(find.text('Marcador por entrada'.toUpperCase()), findsOneWidget);
    expect(find.text('Box score'.toUpperCase()), findsOneWidget);
    expect(find.text('Totales'), findsOneWidget);
    expect(find.text('Hecho con LineupIQ'), findsOneWidget);
  });

  testWidgets(
    'la tarjeta anota quién fue golpeado y quién hizo un sacrificio',
    (tester) async {
      tester.view.physicalSize = const Size(600, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        tarjeta(datosDeEjemplo(conGolpeados: true), GlobalKey()),
      );
      expect(
        find.text(
          'Golpeados (HBP): Ana Ejemplo · '
          'Elevados de sacrificio (SF): Beto Ejemplo',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Sin ellos no hay nota.
      await tester.pumpWidget(tarjeta(datosDeEjemplo(), GlobalKey()));
      expect(find.textContaining('Golpeados'), findsNothing);
      expect(find.textContaining('sacrificio'), findsNothing);
    },
  );

  testWidgets('capturar una vista previa que no existe lanza una falla', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox());

    await expectLater(capturarPng(GlobalKey()), throwsA(isA<FallaRegla>()));
  });
}
