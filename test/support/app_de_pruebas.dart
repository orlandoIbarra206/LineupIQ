import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/app/lineup_app.dart';
import 'package:lineupiq/app/proveedores.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/data/repositorio_jugador_drift.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';

/// Base en memoria de la prueba en curso.
BaseDeDatos? _db;

/// Deja correr el trabajo real de la base de datos (que no avanza con el reloj
/// falso de las pruebas de widgets) y luego asienta la interfaz.
Future<void> esperarDatos(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  await tester.pumpAndSettle();
}

/// Abre la app con una base en memoria, en un teléfono de 390×844.
Future<BaseDeDatos> abrirApp(
  WidgetTester tester, {
  bool conEquipo = false,
  Size tamano = const Size(390, 844),
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final BaseDeDatos db = _db = BaseDeDatos(NativeDatabase.memory());

  if (conEquipo) {
    final ProviderContainer previo = ProviderContainer(
      overrides: [baseDeDatosProvider.overrideWithValue(db)],
    );
    await tester.runAsync(
      () => previo
          .read(equipoRepositorioProvider)
          .crear(nombre: 'Equipo Ejemplo', tipoJuego: TipoJuego.slowpitch),
    );
    previo.dispose();
  }

  await tester.pumpWidget(
    ProviderScope(
      overrides: [baseDeDatosProvider.overrideWithValue(db)],
      child: const LineupIqApp(),
    ),
  );
  await esperarDatos(tester);
  return db;
}

/// Prueba de widgets con la app abierta. Al terminar desmonta el árbol *dentro*
/// de la prueba y deja correr los temporizadores de Drift (cierre de streams);
/// si no, Flutter los reporta como pendientes.
void testApp(String descripcion, Future<void> Function(WidgetTester) cuerpo) {
  testWidgets(descripcion, (WidgetTester tester) async {
    await cuerpo(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
    await tester.runAsync(() async => _db?.close());
    _db = null;
  });
}

/// Agrega un jugador directamente en la base (para preparar una prueba).
Future<Jugador> sembrarJugador(
  WidgetTester tester,
  BaseDeDatos db, {
  required String nombre,
  Posicion posicion = Posicion.shortstop,
  int? numero,
}) async {
  final Jugador? jugador = await tester.runAsync(() async {
    final EquipoFila equipo = await db.select(db.equipos).getSingle();
    final RepositorioJugadorDrift repo = RepositorioJugadorDrift(
      db,
      () => 'jugador-${nombre.hashCode}',
      DateTime.now,
    );
    return repo.crear(
      equipoId: equipo.id,
      nombre: nombre,
      posicion: posicion,
      numero: numero,
    );
  });
  return jugador!;
}
