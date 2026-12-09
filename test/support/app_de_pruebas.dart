import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/app/lineup_app.dart';
import 'package:lineupiq/app/proveedores.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/data/derivador_pbkdf2.dart';
import 'package:lineupiq/core/data/repositorio_autenticacion_local.dart';
import 'package:lineupiq/core/data/repositorio_evento_drift.dart';
import 'package:lineupiq/core/data/repositorio_juego_drift.dart';
import 'package:lineupiq/core/data/repositorio_jugador_drift.dart';
import 'package:lineupiq/core/data/repositorio_preferencia_drift.dart';
import 'package:lineupiq/core/domain/entidades.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/features/captura/domain/jugada.dart';
import 'package:lineupiq/features/captura/domain/maquina_juego.dart';
import 'package:lineupiq/features/captura/domain/situacion_juego.dart';

import 'almacen_rapido_falso.dart';
import 'nube_falsa.dart';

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

/// La cuenta con la que arranca la app en una prueba.
enum AccesoInicial {
  /// Instalación nueva: no hay cuenta (la app abre en "Crea tu cuenta").
  sinCuenta,

  /// Hay cuenta pero la app está bloqueada, como al abrirla de cero.
  bloqueada,

  /// Hay cuenta y la sesión ya está abierta (como en cualquier uso normal
  /// después de entrar). Es lo normal en las pruebas de las demás pantallas.
  abierta,
}

/// Datos de la cuenta que `abrirApp` crea (salvo `AccesoInicial.sinCuenta`).
const String usuarioDePrueba = 'Entrenador Ejemplo';
const String contrasenaDePrueba = 'clave-de-prueba';

/// Iteraciones del hash en las pruebas: las justas para que sea el mismo
/// algoritmo y no se note el tiempo (la app real usa 150 000).
const int iteracionesDePrueba = 2;

/// El código de recuperación (ya formateado) de la cuenta que creó `abrirApp`.
String codigoDeRecuperacionDePrueba = '';

RepositorioAutenticacionLocal? _auth;

CuentaNubeFalsa _nube = CuentaNubeFalsa();
AlmacenNubeFalso _almacenNube = AlmacenNubeFalso();

/// La cuenta y la base en la nube (falsas) de la prueba en curso.
CuentaNubeFalsa get nubeDePrueba => _nube;
AlmacenNubeFalso get almacenNubeDePrueba => _almacenNube;
AlmacenDeLlaveRapidaFalso? _rapida;

/// El almacén falso de la llave protegida por el PIN del teléfono (en la prueba
/// en curso), para simular que se cancela el PIN o que se pierde la llave.
AlmacenDeLlaveRapidaFalso get llaveRapidaDePrueba => _rapida!;

/// El repositorio de acceso de la prueba en curso, para mirarlo o llamarlo
/// directamente.
RepositorioAutenticacionLocal get autenticacionDePrueba => _auth!;

/// Abre la app con una base en memoria, en un teléfono de 390×844.
///
/// [acceso] dice si hay cuenta y si está abierta (por omisión sí, como después
/// de entrar). [conEntradaRapida] deja activada la entrada con el PIN del
/// teléfono (con un almacén falso). [reloj] sustituye al reloj de la app y de la cuenta, para probar
/// el bloqueo automático y las esperas sin esperar de verdad.
Future<BaseDeDatos> abrirApp(
  WidgetTester tester, {
  bool conEquipo = false,
  AccesoInicial acceso = AccesoInicial.abierta,
  bool conEntradaRapida = false,
  Reloj? reloj,
  Size tamano = const Size(390, 844),
  List<Override> overrides = const <Override>[],
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final BaseDeDatos db = _db = BaseDeDatos(NativeDatabase.memory());
  final Reloj ahora = reloj ?? DateTime.now;
  _nube = CuentaNubeFalsa();
  _almacenNube = AlmacenNubeFalso();

  // La cuenta se crea con otra instancia del repositorio y se le pasa a la app
  // ya armada: así la sesión abierta (que solo vive en memoria) llega abierta.
  final RepositorioAutenticacionLocal auth = _auth =
      RepositorioAutenticacionLocal(
        RepositorioPreferenciaDrift(db, ahora),
        const DerivadorPbkdf2Directo(),
        ahora,
        iteraciones: iteracionesDePrueba,
        azar: Random(7),
        almacenRapida: _rapida = AlmacenDeLlaveRapidaFalso(),
      );
  if (acceso != AccesoInicial.sinCuenta) {
    await tester.runAsync(() async {
      codigoDeRecuperacionDePrueba = await auth.crearCuenta(
        usuario: usuarioDePrueba,
        contrasena: contrasenaDePrueba,
      );
      if (conEntradaRapida) await auth.activarEntradaRapida(contrasenaDePrueba);
      if (acceso == AccesoInicial.bloqueada) await auth.cerrarSesion();
    });
  }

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
      overrides: [
        baseDeDatosProvider.overrideWithValue(db),
        autenticacionRepositorioProvider.overrideWithValue(auth),
        // La cuenta se lee de las mismas preferencias que usa `auth`.
        preferenciaAccesoProvider.overrideWithValue(
          RepositorioPreferenciaDrift(db, ahora),
        ),
        cuentaNubeProvider.overrideWithValue(_nube),
        almacenNubeProvider.overrideWithValue(_almacenNube),
        if (reloj != null) relojProvider.overrideWithValue(reloj),
        ...overrides,
      ],
      // La frontera permite sacar una imagen de la pantalla (ver `capturas.dart`).
      child: RepaintBoundary(key: raizDeCaptura, child: const LineupIqApp()),
    ),
  );
  await esperarDatos(tester);
  return db;
}

/// La raíz de la app en la prueba en curso, para fotografiarla.
final GlobalKey raizDeCaptura = GlobalKey(debugLabel: 'raiz-de-captura');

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

/// Desplaza la lista principal hasta que [finder] sea visible y lo toca.
Future<void> tocarConScroll(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  // Que quede entero a la vista: tocar su centro cuando solo asoma una parte
  // puede caer fuera de la lista (por ejemplo, sobre el botón fijo de abajo).
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

/// Ejecuta un trabajo de base de datos como lo haría la propia app: en la zona
/// de la prueba, dejando correr el reloj real entre cuadro y cuadro.
///
/// `tester.runAsync` no sirve cuando la pantalla ya escucha consultas: sus
/// escuchas viven en la zona del reloj falso y varias escrituras seguidas se
/// quedan esperando a que ese reloj avance. Aquí se alternan una espera real
/// y un `pump` hasta que el trabajo termina.
Future<T> ejecutarEnBase<T>(
  WidgetTester tester,
  Future<T> Function() trabajo,
) async {
  T? resultado;
  Object? error;
  StackTrace? pila;
  bool listo = false;
  trabajo().then(
    (T valor) {
      resultado = valor;
      listo = true;
    },
    onError: (Object e, StackTrace s) {
      error = e;
      pila = s;
      listo = true;
    },
  );
  for (int i = 0; i < 400 && !listo; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 10));
  }
  if (!listo) throw StateError('El trabajo de base de datos no terminó');
  if (error != null) Error.throwWithStackTrace(error!, pila!);
  return resultado as T;
}

/// Agrega un juego programado directamente en la base (para preparar una
/// prueba). Sin asistencia ni orden salvo que se indiquen.
Future<Juego> sembrarJuego(
  WidgetTester tester,
  BaseDeDatos db, {
  required String rival,
  CategoriaJuego categoria = CategoriaJuego.temporada,
  DateTime? fechaHora,
  Map<String, bool> asistencia = const <String, bool>{},
  List<String> orden = const <String>[],
  EstadoJuego estado = EstadoJuego.programado,
  TipoJuego tipoJuego = TipoJuego.slowpitch,
  String? lugar,
}) {
  return ejecutarEnBase<Juego>(tester, () async {
    final EquipoFila equipo = await db.select(db.equipos).getSingle();
    int contador = 0;
    final RepositorioJuegoDrift repo = RepositorioJuegoDrift(
      db,
      () => 'juego-${rival.hashCode}-${contador++}',
      DateTime.now,
    );
    Juego creado = await repo.programar(
      NuevoJuego(
        equipoId: equipo.id,
        categoria: categoria,
        tipoJuego: tipoJuego,
        lugar: lugar,
        rival: rival,
        fechaHora: fechaHora ?? DateTime.utc(2026, 6, 6, 18),
      ),
      asistencia: asistencia,
      orden: orden,
    );
    // Un juego solo llega a finalizado pasando por en curso.
    if (estado == EstadoJuego.finalizado) {
      await repo.cambiarEstado(creado.id, EstadoJuego.enCurso);
    }
    if (estado != EstadoJuego.programado) {
      creado = await repo.cambiarEstado(creado.id, estado);
    }
    return creado;
  });
}

/// Agrega un jugador directamente en la base (para preparar una prueba).
Future<Jugador> sembrarJugador(
  WidgetTester tester,
  BaseDeDatos db, {
  required String nombre,
  Posicion posicion = Posicion.shortstop,
  int? numero,
}) {
  return ejecutarEnBase<Jugador>(tester, () async {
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
}

/// Anota [turnos] (jugador y resultado) en un juego **en curso**, con las
/// reglas estándar de avance de corredores, igual que la captura en vivo.
/// [carrerasRival] fija las del rival por entrada (1.ª, 2.ª…).
Future<void> sembrarTurnos(
  WidgetTester tester,
  BaseDeDatos db,
  Juego juego,
  List<(String jugadorId, TipoResultado resultado)> turnos, {
  List<int> carrerasRival = const <int>[],
}) {
  return ejecutarEnBase<void>(tester, () async {
    int contador = 0;
    final RepositorioEventoDrift repo = RepositorioEventoDrift(
      db,
      () => 'evento-${juego.id}-${contador++}',
      DateTime.now,
    );
    SituacionJuego situacion = const SituacionJuego();
    for (final (String jugadorId, TipoResultado resultado) in turnos) {
      final Jugada jugada = MaquinaJuego.resolver(
        situacion,
        resultado,
        jugadorId,
      );
      await repo.agregar(
        MaquinaJuego.construirEvento(
          juegoId: juego.id,
          mitad: juego.nuestraMitad,
          situacion: situacion,
          jugada: jugada,
        ),
      );
      situacion = MaquinaJuego.aplicar(situacion, jugada);
    }
    for (int i = 0; i < carrerasRival.length; i++) {
      await repo.establecerCarrerasRival(juego.id, i + 1, carrerasRival[i]);
    }
  });
}

/// Pasa un juego en curso a finalizado.
Future<void> terminarJuegoSembrado(
  WidgetTester tester,
  BaseDeDatos db,
  Juego juego,
) {
  return ejecutarEnBase<void>(tester, () async {
    int contador = 0;
    await RepositorioJuegoDrift(
      db,
      () => 'fin-${juego.id}-${contador++}',
      DateTime.now,
    ).cambiarEstado(juego.id, EstadoJuego.finalizado);
  });
}
