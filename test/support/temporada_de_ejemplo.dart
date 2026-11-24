import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/design_system/design_system.dart';

import 'app_de_pruebas.dart';

/// Una temporada de ejemplo con números fáciles de comprobar.
///
/// Cuatro jugadores y dos juegos de temporada terminados (Slowpitch), uno por
/// semana:
///
/// | Juego | Semana | Resultado | Turnos |
/// |---|---|---|---|
/// | Cuervos | 1 | gana 1 – 0 | Ana jonrón y ponche; los demás, solo ponches |
/// | Tigres | 2 | pierde 0 – 2 | Ana sencillo y doble; Carla sencillo; el resto, ponches |
///
/// Por jugador (AB-H → AVG): Ana 4-3 (.750, la líder), Carla 4-1 (.250),
/// Beto 4-0 y Dani 4-0 (.000). Del equipo: 16 turnos, 4 hits, 8 bases totales:
/// AVG .250, OBP .250, SLG .500, OPS .750. Por semana: .125 y .375 (+.250).
/// Récord 1-1.
final class TemporadaDeEjemplo {
  const TemporadaDeEjemplo({
    required this.ana,
    required this.beto,
    required this.carla,
    required this.dani,
    required this.cuervos,
    this.tigres,
  });

  final Jugador ana;
  final Jugador beto;
  final Jugador carla;
  final Jugador dani;
  final Juego cuervos;
  final Juego? tigres;

  List<String> get orden => <String>[ana.id, beto.id, carla.id, dani.id];
}

/// Siembra [TemporadaDeEjemplo]. Con [soloElPrimero] queda un único juego (una sola
/// semana, sin tendencia posible).
Future<TemporadaDeEjemplo> sembrarTemporada(
  WidgetTester tester,
  BaseDeDatos db, {
  bool soloElPrimero = false,
}) async {
  final Jugador ana = await sembrarJugador(
    tester,
    db,
    nombre: 'Ana Ejemplo',
    numero: 7,
  );
  final Jugador beto = await sembrarJugador(tester, db, nombre: 'Beto Ejemplo');
  final Jugador carla = await sembrarJugador(
    tester,
    db,
    nombre: 'Carla Ejemplo',
  );
  final Jugador dani = await sembrarJugador(tester, db, nombre: 'Dani Ejemplo');
  final Map<String, bool> asistencia = <String, bool>{
    for (final Jugador j in <Jugador>[ana, beto, carla, dani]) j.id: true,
  };
  final List<String> orden = <String>[ana.id, beto.id, carla.id, dani.id];

  const TipoResultado k = TipoResultado.ponche;
  const TipoResultado s = TipoResultado.sencillo;

  final Juego cuervos = await sembrarJuego(
    tester,
    db,
    rival: 'Cuervos',
    fechaHora: DateTime(2026, 6, 3, 12),
    asistencia: asistencia,
    orden: orden,
    estado: EstadoJuego.enCurso,
  );
  await sembrarTurnos(tester, db, cuervos, <(String, TipoResultado)>[
    (ana.id, TipoResultado.homerun),
    (beto.id, k),
    (carla.id, k),
    (dani.id, k),
    (ana.id, k),
    (beto.id, k),
    (carla.id, k),
    (dani.id, k),
  ]);
  await terminarJuegoSembrado(tester, db, cuervos);
  if (soloElPrimero) {
    return TemporadaDeEjemplo(
      ana: ana,
      beto: beto,
      carla: carla,
      dani: dani,
      cuervos: cuervos,
    );
  }

  final Juego tigres = await sembrarJuego(
    tester,
    db,
    rival: 'Tigres',
    fechaHora: DateTime(2026, 6, 10, 12),
    asistencia: asistencia,
    orden: orden,
    estado: EstadoJuego.enCurso,
  );
  await sembrarTurnos(
    tester,
    db,
    tigres,
    <(String, TipoResultado)>[
      (ana.id, s),
      (beto.id, k),
      (carla.id, k),
      (dani.id, k),
      (ana.id, TipoResultado.doble),
      (beto.id, k),
      (carla.id, s),
      (dani.id, k),
    ],
    carrerasRival: <int>[2],
  );
  await terminarJuegoSembrado(tester, db, tigres);

  return TemporadaDeEjemplo(
    ana: ana,
    beto: beto,
    carla: carla,
    dani: dani,
    cuervos: cuervos,
    tigres: tigres,
  );
}

/// Toca una pestaña de la barra inferior y deja asentar los datos.
Future<void> irAPestana(WidgetTester tester, String nombre) async {
  await tester.tap(
    find.descendant(of: find.byType(LiqNavBar), matching: find.text(nombre)),
  );
  await tester.pumpAndSettle();
  await esperarDatos(tester);
}

/// Lleva a la vista un elemento de una lista desplazable (sin tocarlo).
Future<void> mostrar(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// El valor de una [LiqMetricCard] por su clave.
String valorDeMetrica(WidgetTester tester, String clave) =>
    tester.widget<LiqMetricCard>(find.byKey(ValueKey<String>(clave))).value;
