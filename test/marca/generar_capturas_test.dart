import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/app/enrutador.dart';
import 'package:lineupiq/app/lineup_app.dart';
import 'package:lineupiq/app/rutas.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/data/repositorio_equipo_drift.dart';
import 'package:lineupiq/core/data/repositorio_evento_drift.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/features/captura/domain/jugada.dart';
import 'package:lineupiq/features/captura/domain/maquina_juego.dart';
import 'package:lineupiq/features/captura/domain/situacion_juego.dart';
import 'package:lineupiq/features/inicio/presentation/inicio_pantalla.dart';

import '../support/app_de_pruebas.dart';
import '../support/capturas.dart';

/// Genera las capturas de la ficha de la tienda (`imagen2.png` … `imagen8.png`)
/// en la raíz del repositorio (`imagen1.png` es el logo: la tienda usa la primera
/// imagen como ícono, ver `generar_icono_test.dart`): las pantallas reales de la app, con las fuentes de
/// la app y una temporada **de ejemplo** (equipo, jugadores y rivales ficticios).
///
/// No forma parte de la suite normal; se corre a propósito con
///
///     $env:GENERAR_MARCA = '1'; flutter test test/marca
const List<(String, int, Posicion)> _plantilla = <(String, int, Posicion)>[
  ('Diego Ramírez', 7, Posicion.shortstop),
  ('Mateo López', 12, Posicion.jardinCentral),
  ('Andrés Torres', 3, Posicion.primeraBase),
  ('Bruno Salas', 21, Posicion.jardinIzquierdo),
  ('Iván Cruz', 5, Posicion.terceraBase),
  ('Pablo Nieto', 9, Posicion.catcher),
  ('Hugo Ríos', 14, Posicion.segundaBase),
  ('Saúl Medina', 2, Posicion.jardinDerecho),
  ('Omar Vega', 18, Posicion.pitcher),
  ('Raúl Ortega', 11, Posicion.jardineroExtra),
];

/// Un resultado al azar, con mejores números para quien tenga más [talento].
TipoResultado _resultado(Random azar, double talento) {
  final double r = azar.nextDouble() * 100;
  final double bono = talento * 10;
  if (r < 20 + bono) return TipoResultado.sencillo;
  if (r < 28 + bono * 1.4) return TipoResultado.doble;
  if (r < 30 + bono * 1.5) return TipoResultado.triple;
  if (r < 33 + bono * 1.9) return TipoResultado.homerun;
  if (r < 42 + bono * 2.0) return TipoResultado.basePorBolas;
  if (r < 53 + bono) return TipoResultado.ponche;
  if (r < 57 + bono) return TipoResultado.error;
  return TipoResultado.out;
}

/// Juega las siete entradas de [juego] y fija las carreras del rival para que
/// el partido se gane o se pierda según [ganado].
Future<void> _jugarCompleto(
  WidgetTester tester,
  BaseDeDatos db,
  Juego juego,
  List<Jugador> orden, {
  required int semilla,
  required bool ganado,
}) {
  return ejecutarEnBase<void>(tester, () async {
    final Random azar = Random(semilla);
    int contador = 0;
    final RepositorioEventoDrift repo = RepositorioEventoDrift(
      db,
      () => 'ev-${juego.id}-${contador++}',
      DateTime.now,
    );
    SituacionJuego situacion = const SituacionJuego();
    int outs = 0;
    int carreras = 0;
    for (int turno = 0; outs < 21 && turno < 60; turno++) {
      final int i = turno % orden.length;
      final double talento = i < 4 ? 0.9 - i * 0.15 : 0.1;
      final Jugada jugada = MaquinaJuego.resolver(
        situacion,
        _resultado(azar, talento),
        orden[i].id,
      );
      final NuevoEventoTurno evento = MaquinaJuego.construirEvento(
        juegoId: juego.id,
        mitad: juego.nuestraMitad,
        situacion: situacion,
        jugada: jugada,
      );
      await repo.agregar(evento);
      outs += evento.outsGenerados;
      carreras += evento.carrerasAnotadas;
      situacion = MaquinaJuego.aplicar(situacion, jugada);
    }
    final int rival = ganado ? max(0, carreras - 3) : carreras + 2;
    for (int entrada = 1; entrada <= 7; entrada++) {
      final int enEsta = rival ~/ 7 + (entrada <= rival % 7 ? 1 : 0);
      if (enEsta > 0) {
        await repo.establecerCarrerasRival(juego.id, entrada, enEsta);
      }
    }
  });
}

void main() {
  final bool activo = Platform.environment['GENERAR_MARCA'] == '1';

  setUpAll(cargarFuentesReales);

  /// Guarda lo que se ve ahora como `imagen<n>.png` en la raíz.
  Future<void> foto(WidgetTester tester, int n) async {
    await tester.pumpAndSettle();
    await esperarDatos(tester);
    // Todas las imágenes salen con 1290 px de ancho.
    final ui.Image imagen = await imagenActual(
      tester,
      escala: 1290 / tester.view.physicalSize.width,
    );
    await tester.runAsync(() async {
      final data = await imagen.toByteData(format: ui.ImageByteFormat.png);
      File('imagen$n.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  Future<void> ir(WidgetTester tester, String ruta) async {
    ProviderScope.containerOf(tester.element(find.byType(LineupIqApp)))
        .read(enrutadorProvider)
        .go(ruta);
    await tester.pumpAndSettle();
    await esperarDatos(tester);
  }

  group('capturas de la tienda', skip: !activo, () {
    testApp('temporada de ejemplo', (tester) async {
      // El espacio de la barra de estado del teléfono.
      tester.view.padding = const FakeViewPadding(top: 28);
      addTearDown(tester.view.resetPadding);
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        // Un teléfono alto: entra todo el diamante de la captura.
        tamano: const Size(430, 932),
        overrides: <Override>[mostrarCatalogoProvider.overrideWithValue(false)],
      );
      await ejecutarEnBase<void>(tester, () async {
        final EquipoFila equipo = await db.select(db.equipos).getSingle();
        await RepositorioEquipoDrift(db, () => 'x', DateTime.now).actualizar(
          id: equipo.id,
          nombre: 'Halcones',
          tipoJuego: TipoJuego.slowpitch,
        );
      });

      final List<Jugador> jugadores = <Jugador>[];
      for (final (String nombre, int numero, Posicion posicion) in _plantilla) {
        jugadores.add(
          await sembrarJugador(
            tester,
            db,
            nombre: nombre,
            numero: numero,
            posicion: posicion,
          ),
        );
      }
      final List<String> orden = <String>[
        for (final Jugador j in jugadores) j.id,
      ];
      final Map<String, bool> asistencia = <String, bool>{
        for (final String id in orden) id: true,
      };

      final DateTime hoy = DateTime.now();
      DateTime dia(int dias, int hora) =>
          DateTime(hoy.year, hoy.month, hoy.day + dias, hora);

      const List<(String, int, bool)> jugados = <(String, int, bool)>[
        ('Tigres', -31, false),
        ('Leones', -24, true),
        ('Cuervos', -17, true),
        ('Águilas', -10, false),
        ('Toros', -3, true),
      ];
      Juego? ultimo;
      for (int i = 0; i < jugados.length; i++) {
        final (String rival, int dias, bool ganado) = jugados[i];
        final Juego juego = await sembrarJuego(
          tester,
          db,
          rival: rival,
          fechaHora: dia(dias, 11),
          asistencia: asistencia,
          orden: orden,
          estado: EstadoJuego.enCurso,
          lugar: 'Campo Municipal',
        );
        await _jugarCompleto(
          tester,
          db,
          juego,
          jugadores,
          semilla: 11 + i * 7,
          ganado: ganado,
        );
        await terminarJuegoSembrado(tester, db, juego);
        ultimo = juego;
      }
      await sembrarJuego(
        tester,
        db,
        rival: 'Venados',
        fechaHora: dia(4, 10),
        asistencia: asistencia,
        orden: orden,
        lugar: 'Campo Municipal',
      );

      await ir(tester, Rutas.inicio);
      await foto(tester, 2);
      await ir(tester, Rutas.stats);
      await foto(tester, 4);
      await ir(tester, Rutas.jugadorPerfil(jugadores.first.id));
      await foto(tester, 5);
      await ir(tester, Rutas.juegoDetalle(ultimo!.id));
      await foto(tester, 6);
      await ir(tester, Rutas.equipo);
      await foto(tester, 7);
      await ir(tester, Rutas.ajustesDatos);
      await foto(tester, 8);

      // El juego en curso va al final: así no cambia lo que muestra Inicio.
      final Juego enCurso = await sembrarJuego(
        tester,
        db,
        rival: 'Búhos',
        fechaHora: dia(0, 18),
        asistencia: asistencia,
        orden: orden,
        estado: EstadoJuego.enCurso,
        lugar: 'Campo Municipal',
      );
      await sembrarTurnos(
        tester,
        db,
        enCurso,
        <(String, TipoResultado)>[
          (jugadores[0].id, TipoResultado.sencillo),
          (jugadores[1].id, TipoResultado.out),
          (jugadores[2].id, TipoResultado.doble),
        ],
        carrerasRival: <int>[1],
      );
      // Un poco más alta: la ayuda de la captura cabe entera.
      tester.view.physicalSize = const Size(450, 976);
      await ir(tester, Rutas.captura(enCurso.id));
      await foto(tester, 3);
    });
  });
}
