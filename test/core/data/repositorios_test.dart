import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/data/repositorio_equipo_drift.dart';
import 'package:lineupiq/core/data/repositorio_evento_drift.dart';
import 'package:lineupiq/core/data/repositorio_jugador_drift.dart';
import 'package:lineupiq/core/data/repositorio_juego_drift.dart';
import 'package:lineupiq/core/data/repositorio_preferencia_drift.dart';
import 'package:lineupiq/core/data/repositorio_temporada_drift.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/core/errors/falla.dart';

void main() {
  late BaseDeDatos db;
  late RepositorioEquipoDrift equipos;
  late RepositorioJugadorDrift jugadores;
  late RepositorioJuegoDrift juegos;
  late RepositorioEventoDrift eventos;
  late RepositorioPreferenciaDrift preferencias;
  late RepositorioTemporadaDrift temporadas;
  late int contador;
  late DateTime reloj;

  setUp(() {
    db = BaseDeDatos(NativeDatabase.memory());
    contador = 0;
    reloj = DateTime.utc(2026, 5, 1, 12);
    String nuevoId() => 'id-${++contador}';
    DateTime ahora() => reloj = reloj.add(const Duration(seconds: 1));
    equipos = RepositorioEquipoDrift(db, nuevoId, ahora);
    jugadores = RepositorioJugadorDrift(db, nuevoId, ahora);
    juegos = RepositorioJuegoDrift(db, nuevoId, ahora);
    eventos = RepositorioEventoDrift(db, nuevoId, ahora);
    preferencias = RepositorioPreferenciaDrift(db, ahora);
    temporadas = RepositorioTemporadaDrift(db, nuevoId, ahora);
  });

  tearDown(() => db.close());

  Future<Equipo> crearEquipo() =>
      equipos.crear(nombre: 'Equipo Ejemplo', tipoJuego: TipoJuego.slowpitch);

  Future<Juego> crearJuego(String equipoId) => juegos.crear(
    NuevoJuego(
      equipoId: equipoId,
      categoria: CategoriaJuego.temporada,
      tipoJuego: TipoJuego.slowpitch,
      rival: 'Rival Ejemplo',
      fechaHora: DateTime.utc(2026, 5, 10, 18),
      lugar: 'Campo 2',
    ),
  );

  Future<Juego> juegoEnCurso(String equipoId) async {
    final Juego j = await crearJuego(equipoId);
    return juegos.cambiarEstado(j.id, EstadoJuego.enCurso);
  }

  NuevoEventoTurno turno(
    String juegoId,
    String jugadorId, {
    int outsAntes = 0,
    int outsGenerados = 0,
  }) => NuevoEventoTurno(
    juegoId: juegoId,
    jugadorId: jugadorId,
    resultado: TipoResultado.sencillo,
    entrada: 1,
    mitad: Mitad.alta,
    outsAntes: outsAntes,
    outsGenerados: outsGenerados,
    carrerasAnotadas: 0,
    carrerasImpulsadas: 0,
    movimientos: <MovimientoCorredor>[
      MovimientoCorredor(
        jugadorId: jugadorId,
        desde: UbicacionCorredor.bateo,
        hasta: UbicacionCorredor.primera,
      ),
    ],
  );

  group('enums', () {
    test('cada código se convierte de ida y vuelta', () {
      for (final TipoResultado v in TipoResultado.values) {
        expect(TipoResultado.deCodigo(v.codigo), v);
      }
      for (final EstadoJuego v in EstadoJuego.values) {
        expect(EstadoJuego.deCodigo(v.codigo), v);
      }
      for (final Posicion v in Posicion.values) {
        expect(Posicion.deCodigo(v.codigo), v);
      }
      expect(Posicion.values.map((Posicion p) => p.codigo).toSet().length, 11);
      expect(() => TipoJuego.deCodigo('NO_EXISTE'), throwsFormatException);
    });

    test('transiciones de estado del juego', () {
      expect(EstadoJuego.programado.puedePasarA(EstadoJuego.enCurso), isTrue);
      expect(EstadoJuego.programado.puedePasarA(EstadoJuego.cancelado), isTrue);
      expect(
        EstadoJuego.programado.puedePasarA(EstadoJuego.finalizado),
        isFalse,
      );
      expect(EstadoJuego.enCurso.puedePasarA(EstadoJuego.finalizado), isTrue);
      expect(EstadoJuego.enCurso.puedePasarA(EstadoJuego.cancelado), isFalse);
      expect(EstadoJuego.finalizado.puedePasarA(EstadoJuego.enCurso), isFalse);
      expect(
        EstadoJuego.cancelado.puedePasarA(EstadoJuego.programado),
        isFalse,
      );
    });
  });

  group('equipo', () {
    test('sin equipos el activo es nulo y luego aparece el creado', () async {
      expect(await equipos.observarActivo().first, isNull);
      final Equipo creado = await crearEquipo();
      final Equipo? activo = await equipos.observarActivo().first;
      expect(activo?.id, creado.id);
      expect(activo?.nombre, 'Equipo Ejemplo');
      expect(activo?.tipoJuego, TipoJuego.slowpitch);
    });

    test('rechaza un nombre vacío o demasiado largo', () async {
      await expectLater(
        equipos.crear(nombre: '   ', tipoJuego: TipoJuego.fastpitch),
        throwsA(isA<FallaValidacion>()),
      );
      await expectLater(
        equipos.crear(nombre: 'x' * 81, tipoJuego: TipoJuego.fastpitch),
        throwsA(isA<FallaValidacion>()),
      );
    });
  });

  group('jugador', () {
    test('lista por nombre y el borrado es lógico', () async {
      final Equipo e = await crearEquipo();
      final Jugador b = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Beto',
        posicion: Posicion.shortstop,
        numero: 7,
      );
      await jugadores.crear(
        equipoId: e.id,
        nombre: 'Ana',
        posicion: Posicion.jardinCentral,
      );

      final List<Jugador> lista = await jugadores.observarPorEquipo(e.id).first;
      expect(lista.map((Jugador j) => j.nombre), <String>['Ana', 'Beto']);

      await jugadores.eliminar(b.id);
      expect(
        (await jugadores.observarPorEquipo(e.id).first).map((j) => j.nombre),
        <String>['Ana'],
      );
      // La fila sigue en la base: sus turnos futuros no se pierden.
      expect(await db.select(db.jugadores).get(), hasLength(2));
    });

    test('obtener devuelve la posición tipada; actualizar la cambia', () async {
      final Equipo e = await crearEquipo();
      final Jugador creado = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Ana',
        posicion: Posicion.jardinDerecho,
        numero: 9,
      );

      final Jugador leido = await jugadores.obtener(creado.id);
      expect(leido.posicion, Posicion.jardinDerecho);
      expect(leido.numero, 9);

      await jugadores.actualizar(
        Jugador(
          id: creado.id,
          equipoId: e.id,
          nombre: 'Ana María',
          posicion: Posicion.bateadorDesignado,
        ),
      );
      final Jugador cambiado = await jugadores.obtener(creado.id);
      expect(cambiado.nombre, 'Ana María');
      expect(cambiado.posicion, Posicion.bateadorDesignado);
      expect(cambiado.numero, isNull);
    });

    test(
      'observarTodosPorEquipo incluye a quienes se dieron de baja',
      () async {
        final Equipo e = await crearEquipo();
        final Jugador a = await jugadores.crear(
          equipoId: e.id,
          nombre: 'Ana',
          posicion: Posicion.pitcher,
        );
        await jugadores.crear(
          equipoId: e.id,
          nombre: 'Beto',
          posicion: Posicion.catcher,
        );
        await jugadores.eliminar(a.id);

        expect(
          (await jugadores.observarPorEquipo(e.id).first).map((j) => j.nombre),
          <String>['Beto'],
        );
        expect(
          (await jugadores.observarTodosPorEquipo(e.id).first).map(
            (j) => j.nombre,
          ),
          <String>['Ana', 'Beto'],
        );
      },
    );

    test('obtener un jugador eliminado o inexistente falla', () async {
      final Equipo e = await crearEquipo();
      final Jugador j = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Ana',
        posicion: Posicion.catcher,
      );
      await expectLater(
        jugadores.obtener('no-existe'),
        throwsA(isA<FallaNoEncontrado>()),
      );
      await jugadores.eliminar(j.id);
      await expectLater(
        jugadores.obtener(j.id),
        throwsA(isA<FallaNoEncontrado>()),
      );
    });

    test('valida nombre y número, y actualizar un inexistente falla', () async {
      final Equipo e = await crearEquipo();
      await expectLater(
        jugadores.crear(equipoId: e.id, nombre: '', posicion: Posicion.pitcher),
        throwsA(isA<FallaValidacion>()),
      );
      await expectLater(
        jugadores.crear(
          equipoId: e.id,
          nombre: 'Luis',
          posicion: Posicion.pitcher,
          numero: 1000,
        ),
        throwsA(isA<FallaValidacion>()),
      );
      await expectLater(
        jugadores.actualizar(
          Jugador(
            id: 'no-existe',
            equipoId: e.id,
            nombre: 'Luis',
            posicion: Posicion.pitcher,
          ),
        ),
        throwsA(isA<FallaNoEncontrado>()),
      );
    });

    test('las llaves foráneas están activas', () async {
      await expectLater(
        jugadores.crear(
          equipoId: 'equipo-que-no-existe',
          nombre: 'Luis',
          posicion: Posicion.pitcher,
        ),
        throwsA(isA<FallaDatos>()),
      );
    });
  });

  group('juego', () {
    test('nace programado y sigue el ciclo de vida', () async {
      final Equipo e = await crearEquipo();
      final Juego j = await crearJuego(e.id);
      expect(j.estado, EstadoJuego.programado);
      expect(j.entradasProgramadas, 7);
      expect(j.bateadoresEnOrden, 10);
      expect(j.somosLocales, isTrue);
      expect(j.nuestraMitad, Mitad.baja);
      expect(j.iniciadoEn, isNull);

      final Juego enCurso = await juegos.cambiarEstado(
        j.id,
        EstadoJuego.enCurso,
      );
      expect(enCurso.iniciadoEn, isNotNull);

      final Juego fin = await juegos.cambiarEstado(
        j.id,
        EstadoJuego.finalizado,
      );
      expect(fin.finalizadoEn, isNotNull);
    });

    test('una transición inválida lanza FallaRegla', () async {
      final Equipo e = await crearEquipo();
      final Juego j = await crearJuego(e.id);
      await expectLater(
        juegos.cambiarEstado(j.id, EstadoJuego.finalizado),
        throwsA(isA<FallaRegla>()),
      );
      await juegos.cambiarEstado(j.id, EstadoJuego.cancelado);
      await expectLater(
        juegos.cambiarEstado(j.id, EstadoJuego.enCurso),
        throwsA(isA<FallaRegla>()),
      );
    });

    test('solo se edita un juego programado', () async {
      final Equipo e = await crearEquipo();
      final Juego j = await crearJuego(e.id);
      await juegos.actualizar(
        Juego(
          id: j.id,
          equipoId: j.equipoId,
          categoria: CategoriaJuego.amistoso,
          tipoJuego: TipoJuego.fastpitch,
          rival: 'Otro Rival',
          fechaHora: j.fechaHora,
          estado: j.estado,
          somosLocales: false,
          entradasProgramadas: 5,
          bateadoresEnOrden: 10,
        ),
      );
      final Juego editado = await juegos.obtener(j.id);
      expect(editado.rival, 'Otro Rival');
      expect(editado.categoria, CategoriaJuego.amistoso);
      expect(editado.somosLocales, isFalse);

      await juegos.cambiarEstado(j.id, EstadoJuego.enCurso);
      await expectLater(juegos.actualizar(editado), throwsA(isA<FallaRegla>()));
    });

    test('la lista va del más reciente al más antiguo', () async {
      final Equipo e = await crearEquipo();
      await juegos.crear(
        NuevoJuego(
          equipoId: e.id,
          categoria: CategoriaJuego.temporada,
          tipoJuego: TipoJuego.slowpitch,
          rival: 'Antiguo',
          fechaHora: DateTime.utc(2026, 4, 1),
        ),
      );
      await juegos.crear(
        NuevoJuego(
          equipoId: e.id,
          categoria: CategoriaJuego.temporada,
          tipoJuego: TipoJuego.slowpitch,
          rival: 'Reciente',
          fechaHora: DateTime.utc(2026, 6, 1),
        ),
      );
      final List<Juego> lista = await juegos.observarPorEquipo(e.id).first;
      expect(lista.map((Juego j) => j.rival), <String>['Reciente', 'Antiguo']);
    });

    test('rival vacío o entradas fuera de rango se rechazan', () async {
      final Equipo e = await crearEquipo();
      await expectLater(
        juegos.crear(
          NuevoJuego(
            equipoId: e.id,
            categoria: CategoriaJuego.temporada,
            tipoJuego: TipoJuego.slowpitch,
            rival: ' ',
            fechaHora: DateTime.utc(2026, 6, 1),
          ),
        ),
        throwsA(isA<FallaValidacion>()),
      );
      await expectLater(
        juegos.crear(
          NuevoJuego(
            equipoId: e.id,
            categoria: CategoriaJuego.temporada,
            tipoJuego: TipoJuego.slowpitch,
            rival: 'Rival',
            fechaHora: DateTime.utc(2026, 6, 1),
            entradasProgramadas: 0,
          ),
        ),
        throwsA(isA<FallaValidacion>()),
      );
    });
  });

  group('programar un juego', () {
    Future<(Equipo, Jugador, Jugador)> equipoConDosJugadores() async {
      final Equipo e = await crearEquipo();
      final Jugador a = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Ana',
        posicion: Posicion.pitcher,
      );
      final Jugador b = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Beto',
        posicion: Posicion.catcher,
      );
      return (e, a, b);
    }

    NuevoJuego datos(String equipoId, {int bateadores = 9}) => NuevoJuego(
      equipoId: equipoId,
      categoria: CategoriaJuego.amistoso,
      tipoJuego: TipoJuego.slowpitch,
      rival: 'Rival Ejemplo',
      fechaHora: DateTime.utc(2026, 6, 6, 18),
      bateadoresEnOrden: bateadores,
    );

    test('crea el juego con su asistencia y su orden al bat', () async {
      final (Equipo e, Jugador a, Jugador b) = await equipoConDosJugadores();

      final Juego j = await juegos.programar(
        datos(e.id),
        asistencia: <String, bool>{a.id: true, b.id: false},
        orden: <String>[a.id],
      );

      expect(j.estado, EstadoJuego.programado);
      expect(await juegos.obtenerAsistencia(j.id), <String, bool>{
        a.id: true,
        b.id: false,
      });
      expect((await juegos.obtenerAlineacion(j.id))?.jugadorIds, <String>[
        a.id,
      ]);
    });

    test(
      'un orden con alguien que no asiste se rechaza y no crea nada',
      () async {
        final (Equipo e, Jugador a, Jugador b) = await equipoConDosJugadores();

        await expectLater(
          juegos.programar(
            datos(e.id),
            asistencia: <String, bool>{a.id: true, b.id: false},
            orden: <String>[a.id, b.id],
          ),
          throwsA(isA<FallaValidacion>()),
        );
        expect(await db.select(db.juegos).get(), isEmpty); // todo o nada
      },
    );

    test(
      'un orden más largo que el máximo deshace el juego completo',
      () async {
        final (Equipo e, Jugador a, Jugador b) = await equipoConDosJugadores();

        await expectLater(
          juegos.programar(
            datos(e.id, bateadores: 1),
            asistencia: <String, bool>{a.id: true, b.id: true},
            orden: <String>[a.id, b.id],
          ),
          throwsA(isA<FallaValidacion>()),
        );
        expect(await db.select(db.juegos).get(), isEmpty);
        expect(await db.select(db.asistencias).get(), isEmpty);
      },
    );

    test('un jugador que no existe falla sin dejar datos a medias', () async {
      final (Equipo e, Jugador a, _) = await equipoConDosJugadores();

      await expectLater(
        juegos.programar(
          datos(e.id),
          asistencia: <String, bool>{a.id: true, 'fantasma': true},
          orden: <String>[a.id],
        ),
        throwsA(isA<FallaDatos>()),
      );
      expect(await db.select(db.juegos).get(), isEmpty);
    });

    test(
      'reprogramar cambia los datos y reemplaza asistencia y orden',
      () async {
        final (Equipo e, Jugador a, Jugador b) = await equipoConDosJugadores();
        final Juego j = await juegos.programar(
          datos(e.id),
          asistencia: <String, bool>{a.id: true, b.id: true},
          orden: <String>[a.id, b.id],
        );

        await juegos.reprogramar(
          Juego(
            id: j.id,
            equipoId: j.equipoId,
            categoria: j.categoria,
            tipoJuego: j.tipoJuego,
            rival: 'Otro Rival',
            fechaHora: j.fechaHora,
            estado: j.estado,
            somosLocales: j.somosLocales,
            entradasProgramadas: j.entradasProgramadas,
            bateadoresEnOrden: j.bateadoresEnOrden,
          ),
          asistencia: <String, bool>{a.id: false, b.id: true},
          orden: <String>[b.id],
        );

        expect((await juegos.obtener(j.id)).rival, 'Otro Rival');
        expect((await juegos.obtenerAlineacion(j.id))?.jugadorIds, <String>[
          b.id,
        ]);
        expect((await juegos.obtenerAsistencia(j.id))[a.id], isFalse);
      },
    );

    test(
      'un juego que ya empezó no se reprograma ni cambia su plantilla',
      () async {
        final (Equipo e, Jugador a, _) = await equipoConDosJugadores();
        final Juego j = await juegos.programar(
          datos(e.id),
          asistencia: <String, bool>{a.id: true},
          orden: <String>[a.id],
        );
        final Juego enCurso = await juegos.cambiarEstado(
          j.id,
          EstadoJuego.enCurso,
        );

        await expectLater(
          juegos.reprogramar(
            enCurso,
            asistencia: <String, bool>{a.id: false},
            orden: const <String>[],
          ),
          throwsA(isA<FallaRegla>()),
        );
        expect((await juegos.obtenerAsistencia(j.id))[a.id], isTrue);
        expect((await juegos.obtenerAlineacion(j.id))?.jugadorIds, <String>[
          a.id,
        ]);
      },
    );
  });

  group('temporada', () {
    test('crea la temporada activa una sola vez', () async {
      final Equipo e = await crearEquipo();

      final Temporada primera = await temporadas.obtenerOCrearActiva(
        e.id,
        nombrePorDefecto: 'Temporada 2026',
      );
      final Temporada segunda = await temporadas.obtenerOCrearActiva(
        e.id,
        nombrePorDefecto: 'Otro nombre',
      );

      expect(primera.activa, isTrue);
      expect(primera.nombre, 'Temporada 2026');
      expect(segunda.id, primera.id);
      expect(await db.select(db.temporadas).get(), hasLength(1));
    });

    test('rechaza un nombre vacío cuando hay que crearla', () async {
      final Equipo e = await crearEquipo();
      await expectLater(
        temporadas.obtenerOCrearActiva(e.id, nombrePorDefecto: '  '),
        throwsA(isA<FallaValidacion>()),
      );
    });
  });

  group('alineación y asistencia', () {
    test('guarda el orden, lo reemplaza y respeta el máximo', () async {
      final Equipo e = await crearEquipo();
      final Juego j = await crearJuego(e.id);
      final Jugador a = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Ana',
        posicion: Posicion.pitcher,
      );
      final Jugador b = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Beto',
        posicion: Posicion.catcher,
      );

      expect(await juegos.obtenerAlineacion(j.id), isNull);

      await juegos.guardarAlineacion(j.id, <String>[a.id, b.id]);
      expect((await juegos.obtenerAlineacion(j.id))?.jugadorIds, <String>[
        a.id,
        b.id,
      ]);

      await juegos.guardarAlineacion(j.id, <String>[b.id, a.id]);
      expect((await juegos.obtenerAlineacion(j.id))?.jugadorIds, <String>[
        b.id,
        a.id,
      ]);

      await expectLater(
        juegos.guardarAlineacion(j.id, <String>[a.id, a.id]),
        throwsA(isA<FallaValidacion>()),
      );
      await expectLater(
        juegos.guardarAlineacion(
          j.id,
          List<String>.generate(11, (int i) => 'jugador-$i'),
        ),
        throwsA(isA<FallaValidacion>()),
      );
    });

    test('la asistencia se actualiza sin duplicar filas', () async {
      final Equipo e = await crearEquipo();
      final Juego j = await crearJuego(e.id);
      final Jugador a = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Ana',
        posicion: Posicion.pitcher,
      );

      await juegos.guardarAsistencia(j.id, <String, bool>{a.id: true});
      await juegos.guardarAsistencia(j.id, <String, bool>{a.id: false});
      expect(await juegos.obtenerAsistencia(j.id), <String, bool>{a.id: false});
      expect(await db.select(db.asistencias).get(), hasLength(1));
    });
  });

  group('eventos', () {
    test('solo se registran turnos en un juego en curso', () async {
      final Equipo e = await crearEquipo();
      final Juego j = await crearJuego(e.id);
      final Jugador a = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Ana',
        posicion: Posicion.pitcher,
      );
      await expectLater(
        eventos.agregar(turno(j.id, a.id)),
        throwsA(isA<FallaRegla>()),
      );
    });

    test(
      'asigna secuencias, conserva movimientos y observa el flujo',
      () async {
        final Equipo e = await crearEquipo();
        final Juego j = await juegoEnCurso(e.id);
        final Jugador a = await jugadores.crear(
          equipoId: e.id,
          nombre: 'Ana',
          posicion: Posicion.pitcher,
        );

        final EventoTurno uno = await eventos.agregar(turno(j.id, a.id));
        final EventoTurno dos = await eventos.agregar(turno(j.id, a.id));
        expect(<int>[uno.secuencia, dos.secuencia], <int>[1, 2]);

        final List<EventoTurno> lista = await eventos
            .observarPorJuego(j.id)
            .first;
        expect(lista.map((EventoTurno t) => t.secuencia), <int>[1, 2]);
        expect(lista.first.movimientos.single.hasta, UbicacionCorredor.primera);
        expect(lista.first.movimientos.single.jugadorId, a.id);
        expect(lista.first.resultado, TipoResultado.sencillo);
      },
    );

    test('deshacer marca el último y la secuencia no se reutiliza', () async {
      final Equipo e = await crearEquipo();
      final Juego j = await juegoEnCurso(e.id);
      final Jugador a = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Ana',
        posicion: Posicion.pitcher,
      );

      expect(await eventos.deshacerUltimo(j.id), isNull);

      await eventos.agregar(turno(j.id, a.id));
      await eventos.agregar(turno(j.id, a.id));
      final EventoTurno? deshecho = await eventos.deshacerUltimo(j.id);
      expect(deshecho?.secuencia, 2);
      expect(await eventos.observarPorJuego(j.id).first, hasLength(1));

      final EventoTurno nuevo = await eventos.agregar(turno(j.id, a.id));
      expect(nuevo.secuencia, 3);
      // El evento deshecho sigue en la base, con su marca de borrado.
      expect(await db.select(db.eventosTurno).get(), hasLength(3));
    });

    test(
      'reemplazarUltimo cambia el último turno y conserva el historial',
      () async {
        final Equipo e = await crearEquipo();
        final Juego j = await juegoEnCurso(e.id);
        final Jugador a = await jugadores.crear(
          equipoId: e.id,
          nombre: 'Ana',
          posicion: Posicion.pitcher,
        );
        await eventos.agregar(turno(j.id, a.id));
        await eventos.agregar(turno(j.id, a.id));

        final EventoTurno nuevo = await eventos.reemplazarUltimo(
          NuevoEventoTurno(
            juegoId: j.id,
            jugadorId: a.id,
            resultado: TipoResultado.doble,
            entrada: 1,
            mitad: Mitad.alta,
            outsAntes: 0,
            outsGenerados: 0,
            carrerasAnotadas: 0,
            carrerasImpulsadas: 0,
            movimientos: <MovimientoCorredor>[
              MovimientoCorredor(
                jugadorId: a.id,
                desde: UbicacionCorredor.bateo,
                hasta: UbicacionCorredor.segunda,
              ),
            ],
          ),
        );

        expect(nuevo.secuencia, 3); // la secuencia no se reutiliza
        final List<EventoTurno> vigentes = await eventos
            .observarPorJuego(j.id)
            .first;
        expect(vigentes.map((EventoTurno t) => t.secuencia), <int>[1, 3]);
        expect(vigentes.last.resultado, TipoResultado.doble);
        expect(await db.select(db.eventosTurno).get(), hasLength(3));
      },
    );

    test('reemplazarUltimo sin turnos falla y no deja nada', () async {
      final Equipo e = await crearEquipo();
      final Juego j = await juegoEnCurso(e.id);
      final Jugador a = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Ana',
        posicion: Posicion.pitcher,
      );
      await expectLater(
        eventos.reemplazarUltimo(turno(j.id, a.id)),
        throwsA(isA<FallaRegla>()),
      );
      expect(await db.select(db.eventosTurno).get(), isEmpty);
    });

    test(
      'si el reemplazo es inválido el último turno queda como estaba',
      () async {
        final Equipo e = await crearEquipo();
        final Juego j = await juegoEnCurso(e.id);
        final Jugador a = await jugadores.crear(
          equipoId: e.id,
          nombre: 'Ana',
          posicion: Posicion.pitcher,
        );
        await eventos.agregar(turno(j.id, a.id));

        await expectLater(
          eventos.reemplazarUltimo(turno(j.id, a.id, outsAntes: 3)),
          throwsA(isA<FallaValidacion>()),
        );
        final List<EventoTurno> vigentes = await eventos
            .observarPorJuego(j.id)
            .first;
        expect(vigentes.map((EventoTurno t) => t.secuencia), <int>[1]);
      },
    );

    test('rechaza outs imposibles y carreras negativas', () async {
      final Equipo e = await crearEquipo();
      final Juego j = await juegoEnCurso(e.id);
      final Jugador a = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Ana',
        posicion: Posicion.pitcher,
      );
      await expectLater(
        eventos.agregar(turno(j.id, a.id, outsAntes: 2, outsGenerados: 2)),
        throwsA(isA<FallaValidacion>()),
      );
      await expectLater(
        eventos.agregar(turno(j.id, a.id, outsAntes: 3)),
        throwsA(isA<FallaValidacion>()),
      );
    });

    test('las carreras del rival se fijan por entrada sin duplicar', () async {
      final Equipo e = await crearEquipo();
      final Juego j = await juegoEnCurso(e.id);

      await eventos.establecerCarrerasRival(j.id, 1, 2);
      await eventos.establecerCarrerasRival(j.id, 2, 1);
      await eventos.establecerCarrerasRival(j.id, 1, 3);

      final List<CarreraRival> lista = await eventos
          .observarCarrerasRival(j.id)
          .first;
      expect(
        lista.map((CarreraRival c) => (c.entrada, c.carreras)),
        <(int, int)>[(1, 3), (2, 1)],
      );
      await expectLater(
        eventos.establecerCarrerasRival(j.id, 1, -1),
        throwsA(isA<FallaValidacion>()),
      );
    });

    test('observarPorEquipo junta los turnos vigentes de sus juegos', () async {
      final Equipo e = await crearEquipo();
      final Equipo otro = await equipos.crear(
        nombre: 'Otro equipo',
        tipoJuego: TipoJuego.fastpitch,
      );
      final Jugador a = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Ana',
        posicion: Posicion.pitcher,
      );
      final Jugador z = await jugadores.crear(
        equipoId: otro.id,
        nombre: 'Zoe',
        posicion: Posicion.pitcher,
      );

      final Juego uno = await juegoEnCurso(e.id);
      await eventos.agregar(turno(uno.id, a.id));
      await eventos.agregar(turno(uno.id, a.id));
      await eventos.deshacerUltimo(uno.id); // este ya no cuenta
      await eventos.establecerCarrerasRival(uno.id, 1, 2);
      await juegos.cambiarEstado(uno.id, EstadoJuego.finalizado);

      final Juego dos = await juegoEnCurso(e.id);
      await eventos.agregar(turno(dos.id, a.id));
      await eventos.establecerCarrerasRival(dos.id, 1, 1);

      // Un juego que no ha empezado no aporta nada.
      await crearJuego(e.id);

      // Los turnos de otro equipo no se mezclan.
      final Juego ajeno = await juegoEnCurso(otro.id);
      await eventos.agregar(turno(ajeno.id, z.id));
      await eventos.establecerCarrerasRival(ajeno.id, 1, 9);

      final List<EventoTurno> lista = await eventos
          .observarPorEquipo(e.id)
          .first;
      expect(
        lista.map((EventoTurno t) => (t.juegoId, t.secuencia)).toSet(),
        <(String, int)>{(uno.id, 1), (dos.id, 1)},
      );

      final List<CarreraRival> rival = await eventos
          .observarCarrerasRivalPorEquipo(e.id)
          .first;
      expect(
        rival.map((CarreraRival c) => (c.juegoId, c.carreras)).toSet(),
        <(String, int)>{(uno.id, 2), (dos.id, 1)},
      );
    });

    test('observarPorEquipo se actualiza al anotar un turno', () async {
      final Equipo e = await crearEquipo();
      final Juego j = await juegoEnCurso(e.id);
      final Jugador a = await jugadores.crear(
        equipoId: e.id,
        nombre: 'Ana',
        posicion: Posicion.pitcher,
      );

      final List<int> cantidades = <int>[];
      final StreamSubscription<List<EventoTurno>> sub = eventos
          .observarPorEquipo(e.id)
          .listen((List<EventoTurno> l) => cantidades.add(l.length));
      await Future<void>.delayed(Duration.zero);
      await eventos.agregar(turno(j.id, a.id));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await sub.cancel();

      expect(cantidades.first, 0);
      expect(cantidades.last, 1);
    });
  });

  group('preferencias', () {
    test('guarda, reemplaza y devuelve nulo si no existe', () async {
      expect(await preferencias.obtener('modalidad'), isNull);
      await preferencias.guardar('modalidad', 'SLOWPITCH');
      await preferencias.guardar('modalidad', 'FASTPITCH');
      expect(await preferencias.obtener('modalidad'), 'FASTPITCH');
    });

    test('observar avisa de cada cambio, también al borrar', () async {
      final List<String?> vistos = <String?>[];
      final StreamSubscription<String?> sub = preferencias
          .observar('vibracion')
          .listen(vistos.add);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await preferencias.guardar('vibracion', 'false');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await preferencias.guardar('vibracion', 'true');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await preferencias.eliminar('vibracion');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await sub.cancel();

      expect(vistos, <String?>[null, 'false', 'true', null]);
    });

    test('eliminar quita solo esa clave y no falla si no existe', () async {
      await preferencias.guardar('a', '1');
      await preferencias.guardar('b', '2');

      await preferencias.eliminar('a');
      await preferencias.eliminar('no-existe');

      expect(await preferencias.obtener('a'), isNull);
      expect(await preferencias.obtener('b'), '2');
    });
  });

  group('editar equipo', () {
    test(
      'cambia el nombre y la modalidad y se ve en el equipo activo',
      () async {
        final Equipo creado = await crearEquipo();

        final Equipo nuevo = await equipos.actualizar(
          id: creado.id,
          nombre: '  Halcones de Ejemplo ',
          tipoJuego: TipoJuego.fastpitch,
        );

        expect(nuevo.nombre, 'Halcones de Ejemplo');
        expect(nuevo.tipoJuego, TipoJuego.fastpitch);
        final Equipo? activo = await equipos.observarActivo().first;
        expect(activo?.id, creado.id);
        expect(activo?.nombre, 'Halcones de Ejemplo');
        expect(activo?.tipoJuego, TipoJuego.fastpitch);
      },
    );

    test('no toca la modalidad de los juegos que ya existen', () async {
      final Equipo creado = await crearEquipo();
      final Juego juego = await crearJuego(creado.id); // slowpitch

      await equipos.actualizar(
        id: creado.id,
        nombre: creado.nombre,
        tipoJuego: TipoJuego.fastpitch,
      );

      expect((await juegos.obtener(juego.id)).tipoJuego, TipoJuego.slowpitch);
    });

    test(
      'rechaza un nombre vacío o largo y deja el equipo como estaba',
      () async {
        final Equipo creado = await crearEquipo();

        for (final String nombre in <String>['   ', 'x' * 81]) {
          await expectLater(
            equipos.actualizar(
              id: creado.id,
              nombre: nombre,
              tipoJuego: TipoJuego.fastpitch,
            ),
            throwsA(isA<FallaValidacion>()),
          );
        }
        final Equipo? activo = await equipos.observarActivo().first;
        expect(activo?.nombre, 'Equipo Ejemplo');
        expect(activo?.tipoJuego, TipoJuego.slowpitch);
      },
    );

    test('un equipo que no existe lanza FallaNoEncontrado', () async {
      await expectLater(
        equipos.actualizar(
          id: 'no-existe',
          nombre: 'Otro',
          tipoJuego: TipoJuego.slowpitch,
        ),
        throwsA(isA<FallaNoEncontrado>()),
      );
    });
  });
}
