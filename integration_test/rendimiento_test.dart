import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lineupiq/app/enrutador.dart';
import 'package:lineupiq/app/lineup_app.dart';
import 'package:lineupiq/app/proveedores.dart';
import 'package:lineupiq/app/rutas.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/data/derivador_pbkdf2.dart';
import 'package:lineupiq/core/data/repositorio_autenticacion_local.dart';
import 'package:lineupiq/core/data/repositorio_preferencia_drift.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/design_system/design_system.dart';

/// Rendimiento en modo profile (etapa 9): mide cuánto tarda la contraseña con el
/// hash real y los tiempos de cuadro durante una captura larga y al recorrer las
/// estadísticas. Se corre con `flutter drive --profile` (ver
/// `test_driver/rendimiento_driver.dart`).
void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('captura larga y estadísticas con datos', (tester) async {
    final BaseDeDatos db = BaseDeDatos(NativeDatabase.memory());
    addTearDown(db.close);

    // La cuenta con el hash real (150 000 iteraciones, en otro hilo).
    final RepositorioAutenticacionLocal cuenta = RepositorioAutenticacionLocal(
      RepositorioPreferenciaDrift(db, DateTime.now),
      const DerivadorPbkdf2EnHilo(),
      DateTime.now,
      iteracionesCodigo:
          RepositorioAutenticacionLocal.iteracionesCodigoPorOmision,
      cifrarBase: (_) async {},
    );
    final Stopwatch reloj = Stopwatch()..start();
    await cuenta.crearCuenta(
      usuario: 'Entrenador Ejemplo',
      contrasena: 'clave-de-prueba-1',
    );
    debugPrint(
      'RENDIMIENTO crear cuenta (2 hashes): ${reloj.elapsedMilliseconds} ms',
    );
    await cuenta.cerrarSesion();
    reloj
      ..reset()
      ..start();
    await cuenta.iniciarSesion('clave-de-prueba-1');
    debugPrint(
      'RENDIMIENTO entrar con contraseña: ${reloj.elapsedMilliseconds} ms',
    );

    // Datos: un equipo con 10 jugadores y un juego en curso con su orden.
    final ProviderContainer semilla = ProviderContainer(
      overrides: [baseDeDatosProvider.overrideWithValue(db)],
    );
    final Equipo equipo = await semilla
        .read(equipoRepositorioProvider)
        .crear(nombre: 'Equipo Ejemplo', tipoJuego: TipoJuego.slowpitch);
    final List<String> ids = <String>[];
    for (int i = 1; i <= 10; i++) {
      final Jugador j = await semilla
          .read(jugadorRepositorioProvider)
          .crear(
            equipoId: equipo.id,
            nombre: 'Jugador $i Ejemplo',
            posicion: Posicion.shortstop,
            numero: i,
          );
      ids.add(j.id);
    }
    final Juego juego = await semilla
        .read(juegoRepositorioProvider)
        .programar(
          NuevoJuego(
            equipoId: equipo.id,
            categoria: CategoriaJuego.temporada,
            tipoJuego: TipoJuego.slowpitch,
            rival: 'Cuervos',
            fechaHora: DateTime.now(),
          ),
          asistencia: <String, bool>{for (final String id in ids) id: true},
          orden: ids,
        );
    await semilla
        .read(juegoRepositorioProvider)
        .cambiarEstado(juego.id, EstadoJuego.enCurso);
    semilla.dispose();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          baseDeDatosProvider.overrideWithValue(db),
          autenticacionRepositorioProvider.overrideWithValue(cuenta),
        ],
        child: const LineupIqApp(),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 300));

    Future<void> ir(String ruta) async {
      ProviderScope.containerOf(tester.element(find.byType(LineupIqApp)))
          .read(enrutadorProvider)
          .go(ruta);
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
    }

    await ir(Rutas.captura(juego.id));

    // 60 turnos seguidos: la captura es lo que más se usa en pleno juego.
    final List<String> resultados = <String>[
      '1B',
      'Out',
      'K',
      'BB',
      '2B',
      'Out',
      'Error',
      'Out',
    ];
    await binding.traceAction(() async {
      for (int i = 0; i < 60; i++) {
        final Finder boton = find.widgetWithText(
          LiqResultButton,
          resultados[i % resultados.length],
        );
        await tester.tap(boton);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
      }
    }, reportKey: 'captura');

    await ir(Rutas.stats);
    await binding.traceAction(() async {
      for (int i = 0; i < 4; i++) {
        await tester.fling(
          find.byType(Scrollable).first,
          const Offset(0, -400),
          1500,
        );
        await tester.pumpAndSettle();
        await tester.fling(
          find.byType(Scrollable).first,
          const Offset(0, 400),
          1500,
        );
        await tester.pumpAndSettle();
      }
    }, reportKey: 'estadisticas');
  });
}
