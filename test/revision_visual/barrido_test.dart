import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/app/enrutador.dart';
import 'package:lineupiq/app/lineup_app.dart';
import 'package:lineupiq/app/pantallas_de_sistema.dart';
import 'package:lineupiq/app/proveedores.dart';
import 'package:lineupiq/app/rutas.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/core/l10n/l10n.dart';
import 'package:lineupiq/design_system/design_system.dart';

import '../support/app_de_pruebas.dart';
import '../support/capturas.dart';
import '../support/temporada_de_ejemplo.dart';

/// Revisión visual de todas las pantallas (etapa 7).
///
/// Recorre cada pantalla en cinco configuraciones —tres tamaños de teléfono con
/// texto normal y dos con el texto al 200 %— y, por cada una:
///
/// - comprueba que no haya desbordes ni excepciones al dibujar,
/// - pasa las guías de accesibilidad de Flutter (área táctil, etiquetas y
///   contraste del texto),
/// - guarda una imagen en `build/revision_visual/` (un montaje por pantalla).
///
/// Los hallazgos van a `build/revision_visual/hallazgos.txt`. No forma parte de
/// la suite normal: se corre a propósito con
///
///     $env:REVISION_VISUAL = '1'; flutter test test/revision_visual
void main() {
  final bool activo = Platform.environment['REVISION_VISUAL'] == '1';

  setUpAll(() async {
    await cargarFuentesReales();
    File('$carpetaDeCapturas/hallazgos.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync('');
  });

  /// (nombre, tamaño, tamaño del texto)
  const List<(String, Size, double)> configuraciones = <(String, Size, double)>[
    ('A 360×640', Size(360, 640), 1),
    ('B 384×832 (A55)', Size(384, 832), 1),
    ('C 430×932', Size(430, 932), 1),
    ('D 384×832 texto 200%', Size(384, 832), 2),
    ('E 360×640 texto 200%', Size(360, 640), 2),
  ];

  void anotar(String texto) {
    File('$carpetaDeCapturas/hallazgos.txt')
        .writeAsStringSync('$texto\n', mode: FileMode.append);
  }

  /// Revisa la pantalla actual en todas las configuraciones.
  Future<void> revisar(WidgetTester tester, String escena) async {
    final List<(String, ui.Image)> montaje = <(String, ui.Image)>[];
    for (final (String nombre, Size tamano, double texto) in configuraciones) {
      tester.view.physicalSize = tamano;
      tester.platformDispatcher.textScaleFactorTestValue = texto;
      await tester.pumpAndSettle();
      await esperarDatos(tester);

      final Object? excepcion = tester.takeException();
      if (excepcion != null) {
        anotar(
          '[EXCEPCIÓN] $escena · $nombre: '
          '${excepcion.toString().split('\n').first}',
        );
      }
      final List<(String, AccessibilityGuideline)> guias =
          <(String, AccessibilityGuideline)>[
            ('área táctil', androidTapTargetGuideline),
            ('etiquetas', labeledTapTargetGuideline),
            ('contraste', textContrastGuideline),
          ];
      for (final (String guia, AccessibilityGuideline g) in guias) {
        final Evaluation r = await g.evaluate(tester);
        if (!r.passed) {
          anotar(
            '[${guia.toUpperCase()}] $escena · $nombre: '
            '${r.reason?.replaceAll('\n', ' | ')}',
          );
        }
      }
      // Solo se fotografían tres: los otros dos se revisan por las guías.
      if (nombre.startsWith('A') ||
          nombre.startsWith('B') ||
          nombre.startsWith('D')) {
        montaje.add((nombre, await imagenActual(tester)));
      }
    }
    await guardarMontaje(tester, escena, montaje);
    // De regreso al teléfono de referencia con texto normal.
    tester.view.physicalSize = const Size(384, 832);
    tester.platformDispatcher.textScaleFactorTestValue = 1;
    await tester.pumpAndSettle();
  }

  Future<void> ir(WidgetTester tester, String ruta) async {
    final ProviderContainer contenedor = ProviderScope.containerOf(
      tester.element(find.byType(LineupIqApp)),
    );
    contenedor.read(enrutadorProvider).go(ruta);
    await tester.pumpAndSettle();
    await esperarDatos(tester);
  }

  void conLimpieza(WidgetTester tester) {
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  group('revisión visual', skip: !activo, () {
    testApp('primer uso: crear la cuenta y el equipo', (tester) async {
      conLimpieza(tester);
      final SemanticsHandle semantica = tester.ensureSemantics();
      await abrirApp(tester, acceso: AccesoInicial.sinCuenta);
      await revisar(tester, '01_crear_cuenta');
      semantica.dispose();
    });

    testApp('primer uso con equipo de una versión sin cuenta', (tester) async {
      conLimpieza(tester);
      final SemanticsHandle semantica = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true, acceso: AccesoInicial.sinCuenta);
      await revisar(tester, '02_protege_tu_equipo');
      semantica.dispose();
    });

    testApp('bloqueo y recuperación', (tester) async {
      conLimpieza(tester);
      final SemanticsHandle semantica = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true, acceso: AccesoInicial.bloqueada);
      await revisar(tester, '03_bloqueo');
      await ir(tester, Rutas.recuperar);
      await revisar(tester, '04_recuperar');
      semantica.dispose();
    });

    testApp('código de recuperación', (tester) async {
      conLimpieza(tester);
      final SemanticsHandle semantica = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true);
      ProviderScope.containerOf(tester.element(find.byType(LineupIqApp)))
          .read(codigoPendienteProvider.notifier)
          .mostrar('ABCD-EFGH-JKLM-NPQR');
      await tester.pumpAndSettle();
      await revisar(tester, '05_codigo_de_recuperacion');
      semantica.dispose();
    });

    testApp('sin datos: inicio, listas vacías, formularios y ajustes', (
      tester,
    ) async {
      conLimpieza(tester);
      final SemanticsHandle semantica = tester.ensureSemantics();
      await abrirApp(tester, conEquipo: true);

      await revisar(tester, '10_inicio_vacio');
      await ir(tester, Rutas.juegos);
      await revisar(tester, '11_juegos_vacio');
      await ir(tester, Rutas.equipo);
      await revisar(tester, '12_equipo_vacio');
      await ir(tester, Rutas.stats);
      await revisar(tester, '13_estadisticas_vacio');
      await ir(tester, Rutas.lineup);
      await revisar(tester, '14_lineup');
      await ir(tester, Rutas.jugadorNuevo);
      await revisar(tester, '15_jugador_nuevo');
      await ir(tester, Rutas.juegoNuevo);
      await revisar(tester, '16_juego_nuevo');
      await ir(tester, Rutas.ajustes);
      await revisar(tester, '17_ajustes');
      await ir(tester, Rutas.ajustesEquipo);
      await revisar(tester, '18_ajustes_equipo');
      await ir(tester, Rutas.ajustesSeguridad);
      await revisar(tester, '19_seguridad');
      semantica.dispose();
    });

    testApp('con una temporada: inicio, equipo, perfil, stats y box score', (
      tester,
    ) async {
      conLimpieza(tester);
      final SemanticsHandle semantica = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final TemporadaDeEjemplo t = await sembrarTemporada(tester, db);

      await ir(tester, Rutas.inicio);
      await revisar(tester, '20_inicio_con_datos');
      await ir(tester, Rutas.juegos);
      await revisar(tester, '21_juegos_lista');
      await ir(tester, Rutas.equipo);
      await revisar(tester, '22_equipo_lista');
      await ir(tester, Rutas.jugadorPerfil(t.ana.id));
      await revisar(tester, '23_jugador_perfil');
      await ir(tester, Rutas.jugadorEditar(t.ana.id));
      await revisar(tester, '24_jugador_editar');
      await ir(tester, Rutas.stats);
      await revisar(tester, '25_estadisticas');
      await ir(tester, Rutas.juegoDetalle(t.cuervos.id));
      await revisar(tester, '26_detalle_terminado_box_score');
      await ir(tester, Rutas.exportar(t.cuervos.id));
      await revisar(tester, '27_exportar');
      semantica.dispose();
    });

    testApp('juegos programado y en curso, orden al bat y captura', (
      tester,
    ) async {
      conLimpieza(tester);
      final SemanticsHandle semantica = tester.ensureSemantics();
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final TemporadaDeEjemplo t = await sembrarTemporada(
        tester,
        db,
        soloElPrimero: true,
      );
      final Juego programado = await sembrarJuego(
        tester,
        db,
        rival: 'Leones',
        asistencia: <String, bool>{t.ana.id: true, t.beto.id: true},
        orden: <String>[t.ana.id, t.beto.id],
        fechaHora: DateTime.now().add(const Duration(days: 2)),
      );
      final Juego enCurso = await sembrarJuego(
        tester,
        db,
        rival: 'Águilas',
        asistencia: <String, bool>{
          for (final Jugador j in <Jugador>[t.ana, t.beto, t.carla, t.dani])
            j.id: true,
        },
        orden: t.orden,
        estado: EstadoJuego.enCurso,
      );
      await sembrarTurnos(tester, db, enCurso, <(String, TipoResultado)>[
        (t.ana.id, TipoResultado.sencillo),
        (t.beto.id, TipoResultado.ponche),
      ]);

      await ir(tester, Rutas.juegoDetalle(programado.id));
      await revisar(tester, '30_detalle_programado');
      await ir(tester, Rutas.juegoEditar(programado.id));
      await revisar(tester, '31_juego_editar');
      final Finder roster = find.text('Roster disponible');
      await tester.ensureVisible(roster);
      await tester.pumpAndSettle();
      await tester.tap(roster);
      await tester.pumpAndSettle();
      await esperarDatos(tester);
      await revisar(tester, '32_asistencia');
      await ir(tester, Rutas.juegoEditar(programado.id));
      final Finder filaOrden = find.byKey(const ValueKey<String>('fila-orden'));
      await tester.ensureVisible(filaOrden);
      await tester.pumpAndSettle();
      await tester.tap(filaOrden);
      await tester.pumpAndSettle();
      await esperarDatos(tester);
      await revisar(tester, '32_orden_al_bat');
      await ir(tester, Rutas.juegoDetalle(enCurso.id));
      await revisar(tester, '33_detalle_en_curso');
      await ir(tester, Rutas.captura(enCurso.id));
      await revisar(tester, '34_captura_con_corredor');
      semantica.dispose();
    });

    testWidgets('pantallas de sistema: cargando y error', (tester) async {
      conLimpieza(tester);
      tester.view.physicalSize = const Size(384, 832);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final (String nombre, Widget pantalla) in <(String, Widget)>[
        ('40_cargando', const CargandoPantalla()),
        ('41_error_de_datos', const ErrorDatosPantalla()),
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: buildLiqTheme(),
              themeMode: ThemeMode.dark,
              locale: const Locale('es', 'MX'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: RepaintBoundary(key: raizDeCaptura, child: pantalla),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        await guardarCaptura(tester, nombre, escala: 1);
      }
    });
  });
}
