import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/app/proveedores.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/core/domain/servicios.dart';
import 'package:lineupiq/core/errors/falla.dart';

import '../../../support/app_de_pruebas.dart';
import '../../../support/respaldo_falso.dart';
import '../../../support/servicios_falsos.dart';

const ValueKey<String> abrirAjustes = ValueKey<String>('abrir-ajustes');
const ValueKey<String> filaDatos = ValueKey<String>('ajustes-datos');
const ValueKey<String> hacerRespaldo = ValueKey<String>('hacer-respaldo');
const ValueKey<String> ultimoRespaldo = ValueKey<String>('ultimo-respaldo');
const ValueKey<String> errorDatos = ValueKey<String>('error-datos');
const ValueKey<String> exportarEstadisticas = ValueKey<String>(
  'exportar-estadisticas',
);

const ValueKey<String> restaurarInicio = ValueKey<String>(
  'restaurar-respaldo-inicio',
);
const ValueKey<String> elegirRespaldo = ValueKey<String>('elegir-respaldo');
const ValueKey<String> secretoRespaldo = ValueKey<String>('secreto-respaldo');
const ValueKey<String> restaurarRespaldo = ValueKey<String>(
  'restaurar-respaldo',
);
const ValueKey<String> errorRestaurar = ValueKey<String>('error-restaurar');

Future<void> irADatos(WidgetTester tester) async {
  await tester.tap(find.byKey(abrirAjustes));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(filaDatos));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(filaDatos));
  await tester.pumpAndSettle();
}

/// Deja correr el trabajo real de la base y de la pantalla hasta que se cumpla
/// [listo].
Future<void> esperarHasta(WidgetTester tester, bool Function() listo) async {
  for (int i = 0; i < 400 && !listo(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 10));
  }
  await tester.pumpAndSettle();
}

Future<void> escribir(WidgetTester tester, Key campo, String texto) async {
  await tester.enterText(
    find.descendant(of: find.byKey(campo), matching: find.byType(EditableText)),
    texto,
  );
  await tester.pump();
}

void main() {
  group('Respaldo y datos', () {
    testApp('Ajustes lleva a la pantalla y sin respaldo previo lo dice', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);

      await irADatos(tester);

      expect(find.text('Respaldo y datos'), findsOneWidget);
      expect(
        find.text('Todavía no has hecho ningún respaldo.'),
        findsOneWidget,
      );
      expect(find.text('Hacer un respaldo'), findsOneWidget);
      // Cómo se restaura en otro teléfono.
      expect(find.textContaining('Restaurar un respaldo'), findsOneWidget);
      // Las tres hojas de cálculo y el aviso de que no van cifradas.
      await tester.ensureVisible(find.byKey(exportarEstadisticas));
      expect(find.text('Estadísticas de jugadores'), findsOneWidget);
      expect(find.text('Juegos y marcadores'), findsOneWidget);
      expect(find.text('Turnos al bat'), findsOneWidget);
      expect(find.textContaining('No van cifrados'), findsOneWidget);
    });

    testApp('hacer un respaldo lo comparte como archivo y anota cuándo', (
      tester,
    ) async {
      final RespaldoFalso respaldo = RespaldoFalso();
      final ServicioCompartirFalso compartir = ServicioCompartirFalso();
      await abrirApp(
        tester,
        conEquipo: true,
        overrides: <Override>[
          ...respaldo.overrides,
          servicioCompartirProvider.overrideWithValue(compartir),
        ],
      );
      await irADatos(tester);

      await tester.tap(find.byKey(hacerRespaldo));
      await esperarHasta(tester, () => compartir.compartidos.isNotEmpty);
      await esperarHasta(tester, () => false); // deja asentar la preferencia

      expect(respaldo.servicio.creados, 1);
      expect(compartir.compartidos, hasLength(1));
      expect(
        compartir.compartidos.single.nombreArchivo,
        'lineupiq-respaldo-2026-11-26.lineupiq',
      );
      expect(compartir.compartidos.single.bytes, <int>[1, 2, 3, 4]);
      expect(compartir.compartidos.single.tipoMime, 'application/octet-stream');
      expect(find.text('Todavía no has hecho ningún respaldo.'), findsNothing);
      expect(find.textContaining('Último respaldo:'), findsOneWidget);
    });

    testApp('cerrar el menú sin elegir dónde guardarlo no cuenta', (
      tester,
    ) async {
      final RespaldoFalso respaldo = RespaldoFalso();
      final ServicioCompartirFalso compartir = ServicioCompartirFalso()
        ..resultado = ResultadoCompartir.cancelado;
      await abrirApp(
        tester,
        conEquipo: true,
        overrides: <Override>[
          ...respaldo.overrides,
          servicioCompartirProvider.overrideWithValue(compartir),
        ],
      );
      await irADatos(tester);

      await tester.tap(find.byKey(hacerRespaldo));
      await esperarHasta(tester, () => respaldo.servicio.creados == 1);
      await esperarHasta(tester, () => false);

      expect(
        find.text('Todavía no has hecho ningún respaldo.'),
        findsOneWidget,
      );
    });

    testApp('si no se puede preparar el respaldo, avisa y no comparte', (
      tester,
    ) async {
      final RespaldoFalso respaldo = RespaldoFalso();
      respaldo.servicio.fallaAlCrear = const FallaDatos('disco lleno');
      final ServicioCompartirFalso compartir = ServicioCompartirFalso();
      await abrirApp(
        tester,
        conEquipo: true,
        overrides: <Override>[
          ...respaldo.overrides,
          servicioCompartirProvider.overrideWithValue(compartir),
        ],
      );
      await irADatos(tester);

      await tester.tap(find.byKey(hacerRespaldo));
      await esperarHasta(
        tester,
        () => find.byKey(errorDatos).evaluate().isNotEmpty,
      );

      expect(
        find.text('No pudimos preparar el respaldo. Intenta de nuevo.'),
        findsOneWidget,
      );
      expect(compartir.compartidos, isEmpty);
    });
  });

  group('hojas de cálculo', () {
    testApp('exportar estadísticas comparte un CSV con los datos del equipo', (
      tester,
    ) async {
      final ServicioCompartirFalso compartir = ServicioCompartirFalso();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        overrides: <Override>[
          servicioCompartirProvider.overrideWithValue(compartir),
        ],
      );
      final Jugador luis = await sembrarJugador(
        tester,
        db,
        nombre: 'Luis Pérez',
        numero: 7,
      );
      final Juego juego = await sembrarJuego(
        tester,
        db,
        rival: 'Tigres',
        estado: EstadoJuego.enCurso,
        asistencia: <String, bool>{luis.id: true},
        orden: <String>[luis.id],
      );
      await sembrarTurnos(tester, db, juego, <(String, TipoResultado)>[
        (luis.id, TipoResultado.sencillo),
        (luis.id, TipoResultado.ponche),
      ]);
      await irADatos(tester);

      await tester.ensureVisible(find.byKey(exportarEstadisticas));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(exportarEstadisticas));
      await esperarHasta(tester, () => compartir.compartidos.isNotEmpty);

      final Compartido archivo = compartir.compartidos.single;
      expect(archivo.nombreArchivo, startsWith('lineupiq-estadisticas-'));
      expect(archivo.nombreArchivo, endsWith('.csv'));
      expect(archivo.tipoMime, 'text/csv');
      final String csv = utf8.decode(archivo.bytes);
      // Lleva la marca de UTF-8 (que `utf8.decode` quita) para que Excel lea
      // bien los acentos.
      expect(archivo.bytes.take(3), <int>[0xEF, 0xBB, 0xBF]);
      expect(csv.startsWith('Jugador,Número,Posición'), isTrue);
      // Un hit en dos turnos al bat: .500.
      expect(csv, contains('Luis Pérez,7,SS,1,2,1,1,'));
      expect(csv, contains('0.500'));
    });

    testApp('si el sistema no abre el menú de compartir, avisa', (
      tester,
    ) async {
      final ServicioCompartirFalso compartir = ServicioCompartirFalso()
        ..falla = true;
      await abrirApp(
        tester,
        conEquipo: true,
        overrides: <Override>[
          servicioCompartirProvider.overrideWithValue(compartir),
        ],
      );
      await irADatos(tester);

      await tester.ensureVisible(find.byKey(exportarEstadisticas));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(exportarEstadisticas));
      await esperarHasta(
        tester,
        () => find.byKey(errorDatos).evaluate().isNotEmpty,
      );

      expect(
        find.text('No pudimos abrir el menú de compartir. Intenta de nuevo.'),
        findsOneWidget,
      );
    });
  });

  group('restaurar en una instalación nueva', () {
    Future<RespaldoFalso> abrirSinCuenta(WidgetTester tester) async {
      final RespaldoFalso respaldo = RespaldoFalso();
      await abrirApp(
        tester,
        acceso: AccesoInicial.sinCuenta,
        overrides: respaldo.overrides,
      );
      await tocarConScroll(tester, find.byKey(restaurarInicio));
      await tester.pumpAndSettle();
      return respaldo;
    }

    testApp('se elige el archivo, se ve de quién es y se restaura con la '
        'contraseña', (tester) async {
      final RespaldoFalso respaldo = await abrirSinCuenta(tester);

      await tester.tap(find.byKey(elegirRespaldo));
      await tester.pumpAndSettle();
      expect(respaldo.selector.veces, 1);
      expect(find.textContaining('Respaldo de Ana Pérez'), findsOneWidget);

      await escribir(tester, secretoRespaldo, 'mi-clave-de-antes');
      await tester.tap(find.byKey(restaurarRespaldo));
      await tester.pumpAndSettle();

      expect(respaldo.servicio.secretosProbados, <String>['mi-clave-de-antes']);
      expect(respaldo.servicio.restauraciones, 1);
      expect(find.byKey(restaurarRespaldo), findsNothing); // la hoja se cerró
    });

    testApp('una contraseña que no abre el respaldo avisa y se borra', (
      tester,
    ) async {
      final RespaldoFalso respaldo = await abrirSinCuenta(tester);
      respaldo.servicio.fallaAlRestaurar = const FallaRespaldo(
        MotivoRespaldo.secretoIncorrecto,
        'no abre',
      );
      await tester.tap(find.byKey(elegirRespaldo));
      await tester.pumpAndSettle();

      await escribir(tester, secretoRespaldo, 'otra-clave');
      await tester.tap(find.byKey(restaurarRespaldo));
      await tester.pumpAndSettle();

      expect(
        find.text('Esa contraseña o ese código no abre este respaldo.'),
        findsOneWidget,
      );
      expect(respaldo.servicio.restauraciones, 0);
      expect(find.byKey(restaurarRespaldo), findsOneWidget); // sigue la hoja
      final EditableText campo = tester.widget(
        find.descendant(
          of: find.byKey(secretoRespaldo),
          matching: find.byType(EditableText),
        ),
      );
      expect(campo.controller.text, isEmpty);
    });

    testApp('un archivo que no es un respaldo se rechaza al elegirlo', (
      tester,
    ) async {
      final RespaldoFalso respaldo = await abrirSinCuenta(tester);
      respaldo.servicio.fallaAlLeer = const FallaRespaldo(
        MotivoRespaldo.noEsRespaldo,
        'no es',
      );

      await tester.tap(find.byKey(elegirRespaldo));
      await tester.pumpAndSettle();

      expect(
        find.text('Ese archivo no es un respaldo de LineupIQ.'),
        findsOneWidget,
      );
      expect(find.byKey(secretoRespaldo), findsNothing);
      expect(find.byKey(elegirRespaldo), findsOneWidget); // puede elegir otro
    });

    testApp('cerrar el selector sin elegir deja todo como estaba', (
      tester,
    ) async {
      final RespaldoFalso respaldo = await abrirSinCuenta(tester);
      respaldo.selector.elegido = null;

      await tester.tap(find.byKey(elegirRespaldo));
      await tester.pumpAndSettle();

      expect(find.byKey(errorRestaurar), findsNothing);
      expect(find.byKey(elegirRespaldo), findsOneWidget);
    });

    testApp('con una cuenta ya creada la pantalla no ofrece restaurar', (
      tester,
    ) async {
      await abrirApp(tester, acceso: AccesoInicial.bloqueada);

      expect(find.byKey(restaurarInicio), findsNothing);
    });
  });
}
