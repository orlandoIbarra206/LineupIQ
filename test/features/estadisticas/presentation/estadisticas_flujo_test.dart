import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/design_system/design_system.dart';

import '../../../support/app_de_pruebas.dart';
import '../../../support/temporada_de_ejemplo.dart';

void main() {
  group('pestaña Stats', () {
    testApp('sin un solo turno explica cómo llegar a las estadísticas', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);
      await irAPestana(tester, 'Stats');

      expect(find.text('Sin estadísticas todavía'), findsOneWidget);
      // Sin turnos no hay nada que filtrar.
      expect(find.text('Últimos 5'), findsNothing);
    });

    testApp('muestra AVG, OBP, SLG y OPS del equipo en la temporada', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarTemporada(tester, db);
      await irAPestana(tester, 'Stats');

      expect(valorDeMetrica(tester, 'metrica-avg'), '.250');
      expect(valorDeMetrica(tester, 'metrica-obp'), '.250');
      expect(valorDeMetrica(tester, 'metrica-slg'), '.500');
      expect(valorDeMetrica(tester, 'metrica-ops'), '.750');
      expect(find.text('Con 16 turnos al bat en 2 juegos'), findsOneWidget);
      // El filtro de modalidad no aparece: solo hay juegos de Slowpitch.
      expect(find.text('Fastpitch'), findsNothing);
    });

    testApp('el AVG por semana dibuja la gráfica y el cambio', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarTemporada(tester, db);
      await irAPestana(tester, 'Stats');

      expect(find.text('AVG por semana'), findsOneWidget);
      expect(find.byType(LiqLineChart), findsOneWidget);
      // De .125 a .375.
      expect(find.text('+.250'), findsOneWidget);
    });

    testApp('con una sola semana explica por qué no hay tendencia', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarTemporada(tester, db, soloElPrimero: true);
      await irAPestana(tester, 'Stats');

      expect(find.byType(LiqLineChart), findsNothing);
      expect(
        find.text(
          'Hacen falta turnos en al menos dos semanas distintas para ver la '
          'tendencia.',
        ),
        findsOneWidget,
      );
      // Y las tarjetas sí se calculan con ese único juego (1 hit en 8).
      expect(valorDeMetrica(tester, 'metrica-avg'), '.125');
    });

    testApp('Amistosos sin juegos amistosos lo explica y se puede volver', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarTemporada(tester, db);
      await irAPestana(tester, 'Stats');

      await tester.tap(find.text('Amistosos'));
      await tester.pumpAndSettle();
      expect(find.text('Sin turnos con este filtro'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('metrica-avg')), findsNothing);

      await tester.tap(find.text('Temporada'));
      await tester.pumpAndSettle();
      expect(valorDeMetrica(tester, 'metrica-avg'), '.250');
    });

    testApp('un amistoso cuenta en Amistosos y no en la temporada', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final TemporadaDeEjemplo t = await sembrarTemporada(tester, db);
      final Juego amistoso = await sembrarJuego(
        tester,
        db,
        rival: 'Amigos',
        categoria: CategoriaJuego.amistoso,
        fechaHora: DateTime(2026, 6, 17, 12),
        asistencia: <String, bool>{t.beto.id: true},
        orden: <String>[t.beto.id],
        estado: EstadoJuego.enCurso,
      );
      await sembrarTurnos(tester, db, amistoso, <(String, TipoResultado)>[
        (t.beto.id, TipoResultado.sencillo),
        (t.beto.id, TipoResultado.sencillo),
      ]);
      await irAPestana(tester, 'Stats');

      // La temporada no cambia.
      expect(valorDeMetrica(tester, 'metrica-avg'), '.250');

      await tester.tap(find.text('Amistosos'));
      await tester.pumpAndSettle();
      expect(valorDeMetrica(tester, 'metrica-avg'), '1.000');
    });

    testApp('Últimos 5 toma los cinco juegos de temporada más recientes', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final TemporadaDeEjemplo t = await sembrarTemporada(tester, db);
      // Cuatro juegos más: en total seis, y el más antiguo (Cuervos, el del
      // jonrón) queda fuera de "Últimos 5".
      for (int i = 0; i < 4; i++) {
        final Juego j = await sembrarJuego(
          tester,
          db,
          rival: 'Extra $i',
          fechaHora: DateTime(2026, 6, 17 + 7 * i, 12),
          asistencia: <String, bool>{t.beto.id: true},
          orden: <String>[t.beto.id],
          estado: EstadoJuego.enCurso,
        );
        await sembrarTurnos(tester, db, j, <(String, TipoResultado)>[
          (t.beto.id, TipoResultado.ponche),
        ]);
        await terminarJuegoSembrado(tester, db, j);
      }
      await irAPestana(tester, 'Stats');

      // TemporadaDeEjemplo: 4 hits en 20 turnos = .200.
      expect(valorDeMetrica(tester, 'metrica-avg'), '.200');

      await tester.tap(find.text('Últimos 5'));
      await tester.pumpAndSettle();
      // Sin Cuervos quedan Tigres + 4 extras: 3 hits en 12 turnos = .250.
      expect(valorDeMetrica(tester, 'metrica-avg'), '.250');
      expect(find.text('Con 12 turnos al bat en 5 juegos'), findsOneWidget);
    });

    testApp('la modalidad solo se ofrece con las dos y separa los números', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final TemporadaDeEjemplo t = await sembrarTemporada(tester, db);
      final Juego rapido = await sembrarJuego(
        tester,
        db,
        rival: 'Rayos',
        tipoJuego: TipoJuego.fastpitch,
        fechaHora: DateTime(2026, 6, 17, 12),
        asistencia: <String, bool>{t.dani.id: true, t.ana.id: true},
        orden: <String>[t.dani.id, t.ana.id],
        estado: EstadoJuego.enCurso,
      );
      // Dani sencillo y Ana sencillo, Beto y Carla no juegan: 2 de 2 (1.000).
      await sembrarTurnos(tester, db, rapido, <(String, TipoResultado)>[
        (t.dani.id, TipoResultado.sencillo),
        (t.ana.id, TipoResultado.sencillo),
      ]);
      await terminarJuegoSembrado(tester, db, rapido);
      await irAPestana(tester, 'Stats');

      // Ahora hay juegos de las dos modalidades: aparece el filtro.
      expect(find.text('Fastpitch'), findsOneWidget);
      expect(find.text('Slowpitch'), findsOneWidget);
      // Todas: 6 hits en 18 turnos = .333.
      expect(valorDeMetrica(tester, 'metrica-avg'), '.333');

      await tester.tap(find.text('Fastpitch'));
      await tester.pumpAndSettle();
      expect(valorDeMetrica(tester, 'metrica-avg'), '1.000');

      await tester.tap(find.text('Slowpitch'));
      await tester.pumpAndSettle();
      expect(valorDeMetrica(tester, 'metrica-avg'), '.250');

      // El filtro de modalidad sigue ahí aunque el alcance cambie.
      await tester.tap(find.text('Amistosos'));
      await tester.pumpAndSettle();
      expect(find.text('Sin turnos con este filtro'), findsOneWidget);
      expect(find.text('Todas'), findsOneWidget);
    });

    testApp('el filtro elegido se conserva al cambiar de pestaña', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarTemporada(tester, db);
      await irAPestana(tester, 'Stats');
      await tester.tap(find.text('Últimos 5'));
      await tester.pumpAndSettle();

      await irAPestana(tester, 'Equipo');
      expect(find.text('AVG: Últimos 5'), findsOneWidget);
    });
  });

  group('rótulos del filtro', () {
    testApp('Equipo, perfil e Inicio dicen qué modalidad se está viendo', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final TemporadaDeEjemplo t = await sembrarTemporada(tester, db);
      final Juego rapido = await sembrarJuego(
        tester,
        db,
        rival: 'Rayos',
        tipoJuego: TipoJuego.fastpitch,
        fechaHora: DateTime(2026, 6, 17, 12),
        asistencia: <String, bool>{t.ana.id: true},
        orden: <String>[t.ana.id],
        estado: EstadoJuego.enCurso,
      );
      await sembrarTurnos(tester, db, rapido, <(String, TipoResultado)>[
        (t.ana.id, TipoResultado.sencillo),
      ]);
      await irAPestana(tester, 'Stats');
      await tester.tap(find.text('Fastpitch'));
      await tester.pumpAndSettle();

      // El AVG de la plantilla ya es solo de Fastpitch y el rótulo lo dice.
      await irAPestana(tester, 'Equipo');
      expect(find.text('AVG: Temporada · Fastpitch'), findsOneWidget);
      expect(find.text('AVG: Temporada'), findsNothing);

      await tester.tap(find.text('Ana Ejemplo'));
      await tester.pumpAndSettle();
      await esperarDatos(tester);
      expect(find.text('AVG DE TEMPORADA · FASTPITCH'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(LiqEncabezadoAtras),
          matching: find.byType(LiqPressable),
        ),
      );
      await tester.pumpAndSettle();
      await irAPestana(tester, 'Inicio');
      expect(find.text('TEMPORADA · FASTPITCH'), findsOneWidget);
    });
  });

  group('pestaña Equipo con AVG', () {
    testApp('sin turnos no muestra ningún AVG', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarJugador(tester, db, nombre: 'Ana Ejemplo');
      await irAPestana(tester, 'Equipo');

      expect(find.text('—'), findsNothing);
      expect(find.textContaining('AVG:'), findsNothing);
    });

    testApp('ordena de mayor a menor AVG y resalta al mejor', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarTemporada(tester, db);
      await irAPestana(tester, 'Equipo');

      expect(find.text('AVG: Temporada'), findsOneWidget);

      double y(String nombre) => tester.getTopLeft(find.text(nombre)).dy;
      // Ana .750, Carla .250, Beto y Dani .000 (desempate por nombre).
      expect(y('Ana Ejemplo'), lessThan(y('Carla Ejemplo')));
      expect(y('Carla Ejemplo'), lessThan(y('Beto Ejemplo')));
      expect(y('Beto Ejemplo'), lessThan(y('Dani Ejemplo')));

      expect(find.text('.750'), findsOneWidget);
      expect(find.text('.250'), findsOneWidget);
      expect(find.text('.000'), findsNWidgets(2));

      // Solo la cifra de la líder va en el color de acento.
      final LiqTokens tokens = tester.element(find.text('.750')).liq;
      Color? color(String texto) =>
          tester.widget<Text>(find.text(texto).first).style?.color;
      expect(color('.750'), tokens.colors.accent);
      expect(color('.250'), isNot(tokens.colors.accent));
    });

    testApp('quien no ha bateado muestra "—" y queda al final', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarTemporada(tester, db);
      await sembrarJugador(tester, db, nombre: 'Abel Ejemplo');
      await irAPestana(tester, 'Equipo');

      expect(find.text('—'), findsOneWidget);
      // Abel va antes por nombre, pero sin turnos queda detrás de todos.
      double y(String nombre) => tester.getTopLeft(find.text(nombre)).dy;
      expect(y('Dani Ejemplo'), lessThan(y('Abel Ejemplo')));
    });

    testApp('tocar un jugador abre su perfil, no el editor', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarTemporada(tester, db);
      await irAPestana(tester, 'Equipo');

      await tester.tap(find.text('Ana Ejemplo'));
      await tester.pumpAndSettle();
      await esperarDatos(tester);

      expect(find.byKey(const ValueKey<String>('perfil-avg')), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('guardar-jugador')),
        findsNothing,
      );
      expect(find.byType(LiqNavBar), findsNothing); // pantalla completa
    });
  });

  group('perfil del jugador', () {
    Future<TemporadaDeEjemplo> abrirPerfilDeAna(
      WidgetTester tester, {
      bool soloElPrimero = false,
    }) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      final TemporadaDeEjemplo t = await sembrarTemporada(
        tester,
        db,
        soloElPrimero: soloElPrimero,
      );
      await irAPestana(tester, 'Equipo');
      await tester.tap(find.text('Ana Ejemplo'));
      await tester.pumpAndSettle();
      await esperarDatos(tester);
      return t;
    }

    testApp('muestra su AVG, la insignia de mejor del equipo y sus números', (
      tester,
    ) async {
      await abrirPerfilDeAna(tester);

      expect(find.text('Ana Ejemplo'), findsWidgets);
      expect(find.text('Shortstop · #7'), findsOneWidget);
      expect(find.text('AVG DE TEMPORADA'), findsOneWidget);
      expect(find.text('.750'), findsWidgets);
      expect(find.text('Mejor del equipo'), findsOneWidget);
      expect(find.text('Con 4 turnos al bat en 2 juegos'), findsOneWidget);

      String numero(String clave) => tester
          .widget<LiqMetricCard>(find.byKey(ValueKey<String>('numero-$clave')))
          .value;
      expect(numero('ab'), '4');
      expect(numero('h'), '3');
      expect(numero('hr'), '1');
      expect(numero('rbi'), '1'); // la del jonrón
      expect(numero('bb'), '0');
      expect(numero('k'), '1');
    });

    testApp('quien no es el mejor no lleva la insignia', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarTemporada(tester, db);
      await irAPestana(tester, 'Equipo');
      await tester.tap(find.text('Carla Ejemplo'));
      await tester.pumpAndSettle();
      await esperarDatos(tester);

      expect(find.text('Mejor del equipo'), findsNothing);
      expect(find.text('.250'), findsWidgets);
    });

    testApp('la tendencia dibuja el AVG acumulado juego a juego', (
      tester,
    ) async {
      await abrirPerfilDeAna(tester);
      await mostrar(
        tester,
        find.byKey(const ValueKey<String>('perfil-tendencia')),
      );

      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('perfil-tendencia')),
          matching: find.byType(LiqLineChart),
        ),
        findsOneWidget,
      );
    });

    testApp('con un solo juego explica por qué no hay tendencia', (
      tester,
    ) async {
      await abrirPerfilDeAna(tester, soloElPrimero: true);
      await mostrar(
        tester,
        find.byKey(const ValueKey<String>('perfil-tendencia')),
      );

      expect(find.byType(LiqLineChart), findsNothing);
      expect(
        find.text(
          'Hacen falta turnos en al menos dos juegos para ver la tendencia.',
        ),
        findsOneWidget,
      );
    });

    testApp('separa Slowpitch y Fastpitch y usa "—" donde no hay juegos', (
      tester,
    ) async {
      await abrirPerfilDeAna(tester);
      final Finder tarjeta = find.byKey(
        const ValueKey<String>('perfil-modalidades'),
      );
      await mostrar(tester, tarjeta);

      Finder en(String texto) =>
          find.descendant(of: tarjeta, matching: find.text(texto));
      expect(en('Slowpitch'), findsOneWidget);
      expect(en('Fastpitch'), findsOneWidget);
      // Slowpitch: AVG .750 y OPS 2.500 (OBP .750 + SLG 1.750).
      expect(en('.750'), findsOneWidget);
      expect(en('2.500'), findsOneWidget);
      // Fastpitch: sin juegos, ni AVG ni OPS (nunca ".000").
      expect(en('—'), findsNWidgets(2));
    });

    testApp('un jugador sin turnos muestra "—" y lo explica', (tester) async {
      final BaseDeDatos db = await abrirApp(tester, conEquipo: true);
      await sembrarTemporada(tester, db);
      await sembrarJugador(tester, db, nombre: 'Eva Ejemplo');
      await irAPestana(tester, 'Equipo');
      await tester.tap(find.text('Eva Ejemplo'));
      await tester.pumpAndSettle();
      await esperarDatos(tester);

      expect(
        find.text('Todavía no tiene turnos al bat con este filtro.'),
        findsOneWidget,
      );
      expect(find.text('Mejor del equipo'), findsNothing);
      // Sin turnos no hay números que contar.
      expect(find.byKey(const ValueKey<String>('numero-ab')), findsNothing);
    });

    testApp('"Editar jugador" abre el editor desde el perfil', (tester) async {
      await abrirPerfilDeAna(tester);

      await tester.tap(find.byKey(const ValueKey<String>('editar-jugador')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('guardar-jugador')), findsOne);
    });

    testApp('la flecha de regreso vuelve a la plantilla', (tester) async {
      await abrirPerfilDeAna(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(LiqEncabezadoAtras),
          matching: find.byType(LiqPressable),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('perfil-avg')), findsNothing);
      expect(find.byType(LiqNavBar), findsOneWidget);
    });
  });
}
