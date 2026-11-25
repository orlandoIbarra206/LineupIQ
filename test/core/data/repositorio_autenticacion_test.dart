import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/data/credencial.dart';
import 'package:lineupiq/core/data/derivador_pbkdf2.dart';
import 'package:lineupiq/core/data/repositorio_autenticacion_local.dart';
import 'package:lineupiq/core/data/repositorio_equipo_drift.dart';
import 'package:lineupiq/core/data/repositorio_preferencia_drift.dart';
import 'package:lineupiq/core/domain/acceso.dart';
import 'package:lineupiq/core/domain/enums.dart';
import 'package:lineupiq/core/domain/servicios.dart';
import 'package:lineupiq/core/errors/falla.dart';

import '../../support/almacen_rapido_falso.dart';

const String usuario = 'Ana Pérez';
const String clave = 'clave-secreta-1';

void main() {
  late BaseDeDatos db;
  late RepositorioPreferenciaDrift preferencias;
  late DateTime hora;
  int aperturas = 0;

  setUp(() {
    db = BaseDeDatos(NativeDatabase.memory());
    hora = DateTime.utc(2026, 6, 1, 12);
    aperturas = 0;
    preferencias = RepositorioPreferenciaDrift(db, () => hora);
  });

  tearDown(() => db.close());

  /// Un repositorio sobre la misma base: otra instancia = otra "apertura" de la
  /// app (la sesión abierta vive solo en memoria, así que arranca bloqueada).
  /// Cada apertura tiene su propia semilla: como `Random.secure` en la app real,
  /// dos aperturas no repiten sales ni códigos.
  RepositorioAutenticacionLocal abrir({
    int iteraciones = 2,
    int? semilla,
    AlmacenDeLlaveRapida? rapida,
  }) => RepositorioAutenticacionLocal(
    preferencias,
    const DerivadorPbkdf2Directo(),
    () => hora,
    iteraciones: iteraciones,
    azar: Random(semilla ?? ++aperturas),
    almacenRapida: rapida,
  );

  Future<EstadoAcceso> estado(RepositorioAutenticacionLocal r) =>
      r.observarAcceso().first;

  /// Se equivoca [veces] seguidas con la contraseña.
  Future<void> fallar(RepositorioAutenticacionLocal r, int veces) async {
    for (int i = 0; i < veces; i++) {
      await expectLater(
        r.iniciarSesion('incorrecta-$i'),
        throwsA(isA<FallaAcceso>()),
      );
    }
  }

  group('crear la cuenta', () {
    test('sin cuenta el acceso es SinCuenta; crearla la abre', () async {
      final RepositorioAutenticacionLocal auth = abrir();
      expect(await estado(auth), const SinCuenta());

      await auth.crearCuenta(usuario: '  $usuario ', contrasena: clave);

      expect(
        await estado(auth),
        const Abierta(usuario: usuario),
      ); // sin espacios
    });

    test(
      'devuelve un código de recuperación con la forma XXXX-XXXX-XXXX-XXXX',
      () async {
        final String codigo = await abrir().crearCuenta(
          usuario: usuario,
          contrasena: clave,
        );

        expect(codigo, matches(RegExp(r'^[A-Z2-9]{4}(-[A-Z2-9]{4}){3}$')));
        expect(CodigoRecuperacion.tieneForma(codigo), isTrue);
        expect(codigo, isNot(matches(RegExp('[01IO]'))));
      },
    );

    test('la contraseña y el código nunca quedan guardados en claro', () async {
      final String codigo = await abrir().crearCuenta(
        usuario: usuario,
        contrasena: clave,
      );

      final List<PreferenciaFila> filas = await db
          .select(db.preferencias)
          .get();
      final Map<String, String> guardado = <String, String>{
        for (final PreferenciaFila f in filas) f.clave: f.valor,
      };
      expect(
        guardado.keys,
        containsAll(<String>[
          clavePreferenciaUsuario,
          clavePreferenciaContrasena,
          clavePreferenciaRecuperacion,
        ]),
      );
      for (final PreferenciaFila f in filas) {
        expect(f.valor, isNot(contains(clave)), reason: f.clave);
        expect(f.valor, isNot(contains(codigo)), reason: f.clave);
        expect(
          f.valor,
          isNot(contains(CodigoRecuperacion.normalizar(codigo))),
          reason: f.clave,
        );
      }
      // Solo se guardan sus huellas, con sal e iteraciones.
      for (final String k in <String>[
        clavePreferenciaContrasena,
        clavePreferenciaRecuperacion,
      ]) {
        expect(Credencial.decodificar(guardado[k]), isNotNull, reason: k);
      }
    });

    test(
      'la misma contraseña en dos cuentas da huellas distintas (sal)',
      () async {
        await abrir(semilla: 1)
            .crearCuenta(usuario: usuario, contrasena: clave);
        final String primera = (await preferencias.obtener(
          clavePreferenciaContrasena,
        ))!;

        final BaseDeDatos otra = BaseDeDatos(NativeDatabase.memory());
        addTearDown(otra.close);
        await RepositorioAutenticacionLocal(
          RepositorioPreferenciaDrift(otra, () => hora),
          const DerivadorPbkdf2Directo(),
          () => hora,
          iteraciones: 2,
          azar: Random(2),
        ).crearCuenta(usuario: usuario, contrasena: clave);
        final String segunda = (await RepositorioPreferenciaDrift(
          otra,
          () => hora,
        ).obtener(clavePreferenciaContrasena))!;

        expect(primera, isNot(segunda));
      },
    );

    test('con Random.secure dos códigos seguidos no se repiten', () async {
      final Set<String> codigos = <String>{};
      for (int i = 0; i < 20; i++) {
        final BaseDeDatos d = BaseDeDatos(NativeDatabase.memory());
        addTearDown(d.close);
        codigos.add(
          await RepositorioAutenticacionLocal(
            RepositorioPreferenciaDrift(d, () => hora),
            const DerivadorPbkdf2Directo(),
            () => hora,
            iteraciones: 1,
          ).crearCuenta(usuario: usuario, contrasena: clave),
        );
      }
      expect(codigos, hasLength(20));
    });

    test(
      'rechaza un usuario o una contraseña que no sirven, sin guardar nada',
      () async {
        final RepositorioAutenticacionLocal auth = abrir();

        for (final String u in <String>['', '   ', 'x' * 41]) {
          await expectLater(
            auth.crearCuenta(usuario: u, contrasena: clave),
            throwsA(
              isA<FallaValidacion>().having(
                (FallaValidacion f) => f.campo,
                'campo',
                'usuario',
              ),
            ),
            reason: u,
          );
        }
        for (final String c in <String>['', '12345', 'x' * 65]) {
          await expectLater(
            auth.crearCuenta(usuario: usuario, contrasena: c),
            throwsA(
              isA<FallaValidacion>().having(
                (FallaValidacion f) => f.campo,
                'campo',
                'contrasena',
              ),
            ),
            reason: c,
          );
        }
        expect(await estado(auth), const SinCuenta());
        expect(await db.select(db.preferencias).get(), isEmpty);
      },
    );

    test('no se puede crear otra cuenta encima de la que ya hay', () async {
      final RepositorioAutenticacionLocal auth = abrir();
      await auth.crearCuenta(usuario: usuario, contrasena: clave);

      await expectLater(
        auth.crearCuenta(usuario: 'Otra Persona', contrasena: 'otra-clave'),
        throwsA(isA<FallaRegla>()),
      );
      // Ni en esta instancia ni al reabrir la app.
      expect(await estado(auth), const Abierta(usuario: usuario));
      final RepositorioAutenticacionLocal reabierta = abrir();
      await expectLater(
        reabierta.crearCuenta(
          usuario: 'Otra Persona',
          contrasena: 'otra-clave',
        ),
        throwsA(isA<FallaRegla>()),
      );
      await reabierta.iniciarSesion(clave);
      expect(await estado(reabierta), const Abierta(usuario: usuario));
    });

    test(
      'una cuenta a medias (sin su huella) cuenta como que no hay cuenta',
      () async {
        await preferencias.guardar(clavePreferenciaUsuario, usuario);

        expect(await estado(abrir()), const SinCuenta());
      },
    );
  });

  group('entrar', () {
    late String codigo;

    setUp(() async {
      codigo = await abrir().crearCuenta(usuario: usuario, contrasena: clave);
    });

    test('al abrir la app de nuevo la cuenta está bloqueada', () async {
      expect(await estado(abrir()), const Bloqueada(usuario: usuario));
      expect(codigo, isNotEmpty);
    });

    test('la contraseña correcta abre la sesión', () async {
      final RepositorioAutenticacionLocal auth = abrir();

      await auth.iniciarSesion(clave);

      expect(await estado(auth), const Abierta(usuario: usuario));
    });

    test(
      'una contraseña incorrecta lanza FallaAcceso con los intentos que quedan',
      () async {
        final RepositorioAutenticacionLocal auth = abrir();

        for (final int restantes in <int>[4, 3, 2, 1]) {
          await expectLater(
            auth.iniciarSesion('mala'),
            throwsA(
              isA<FallaAcceso>()
                  .having(
                    (FallaAcceso f) => f.intentosRestantes,
                    'restantes',
                    restantes,
                  )
                  .having((FallaAcceso f) => f.esperaHasta, 'espera', isNull),
            ),
          );
        }
        expect(
          await estado(auth),
          const Bloqueada(usuario: usuario, intentosFallidos: 4),
        );
      },
    );

    test(
      'mayúsculas y espacios cuentan: no se "arregla" la contraseña',
      () async {
        final RepositorioAutenticacionLocal auth = abrir();

        for (final String casi in <String>[
          clave.toUpperCase(),
          ' $clave',
          '$clave ',
          clave.substring(1),
        ]) {
          await expectLater(
            auth.iniciarSesion(casi),
            throwsA(isA<FallaAcceso>()),
            reason: '"$casi"',
          );
        }
      },
    );

    test('el quinto fallo seguido obliga a esperar 30 segundos', () async {
      final RepositorioAutenticacionLocal auth = abrir();
      await fallar(auth, 4);

      await expectLater(
        auth.iniciarSesion('mala'),
        throwsA(
          isA<FallaAcceso>()
              .having((FallaAcceso f) => f.intentosRestantes, 'restantes', 0)
              .having(
                (FallaAcceso f) => f.esperaHasta,
                'espera',
                hora.add(const Duration(seconds: 30)),
              ),
        ),
      );
      expect(
        await estado(auth),
        Bloqueada(
          usuario: usuario,
          intentosFallidos: 5,
          esperaHasta: hora.add(const Duration(seconds: 30)),
        ),
      );
    });

    test(
      'durante la espera ni la contraseña correcta entra; pasada, sí',
      () async {
        final RepositorioAutenticacionLocal auth = abrir();
        await fallar(auth, 5);

        // Con la contraseña buena, pero antes de tiempo.
        hora = hora.add(const Duration(seconds: 29));
        await expectLater(
          auth.iniciarSesion(clave),
          throwsA(isA<FallaAcceso>()),
        );
        expect(await estado(auth), isA<Bloqueada>());

        hora = hora.add(const Duration(seconds: 2)); // ya pasaron 31 s
        await auth.iniciarSesion(clave);
        expect(await estado(auth), const Abierta(usuario: usuario));
      },
    );

    test(
      'un intento durante la espera no la alarga ni cuenta como fallo',
      () async {
        final RepositorioAutenticacionLocal auth = abrir();
        await fallar(auth, 5);
        final DateTime fin = hora.add(const Duration(seconds: 30));

        hora = hora.add(const Duration(seconds: 10));
        for (int i = 0; i < 3; i++) {
          await expectLater(
            auth.iniciarSesion('mala'),
            throwsA(isA<FallaAcceso>()),
          );
        }

        expect(
          await estado(auth),
          Bloqueada(usuario: usuario, intentosFallidos: 5, esperaHasta: fin),
        );
      },
    );

    test(
      'cada fallo después alarga la espera: 1 min, 5, 15 y 1 hora',
      () async {
        final RepositorioAutenticacionLocal auth = abrir();
        await fallar(auth, 5);

        for (final Duration espera in <Duration>[
          const Duration(minutes: 1),
          const Duration(minutes: 5),
          const Duration(minutes: 15),
          const Duration(hours: 1),
          const Duration(hours: 1),
        ]) {
          hora = hora.add(
            const Duration(hours: 2),
          ); // la espera anterior ya pasó
          await expectLater(
            auth.iniciarSesion('mala'),
            throwsA(
              isA<FallaAcceso>().having(
                (FallaAcceso f) => f.esperaHasta,
                'espera',
                hora.add(espera),
              ),
            ),
          );
        }
      },
    );

    test(
      'reiniciar la app no devuelve los intentos ni salta la espera',
      () async {
        final RepositorioAutenticacionLocal auth = abrir();
        await fallar(auth, 3);

        // "Cierra y abre la app": otra instancia sobre la misma base.
        final RepositorioAutenticacionLocal reabierta = abrir();
        expect(
          await estado(reabierta),
          const Bloqueada(usuario: usuario, intentosFallidos: 3),
        );
        await fallar(reabierta, 2); // 4.º y 5.º fallo seguidos

        final RepositorioAutenticacionLocal otra = abrir();
        final EstadoAcceso e = await estado(otra);
        expect(e, isA<Bloqueada>());
        expect(
          (e as Bloqueada).esperaHasta,
          hora.add(const Duration(seconds: 30)),
        );
        await expectLater(
          otra.iniciarSesion(clave),
          throwsA(isA<FallaAcceso>()),
        );
      },
    );

    test('un acierto reinicia la cuenta de fallos', () async {
      final RepositorioAutenticacionLocal auth = abrir();
      await fallar(auth, 4);
      await auth.iniciarSesion(clave);
      await auth.cerrarSesion();

      expect(await estado(auth), const Bloqueada(usuario: usuario));
      // Otra vez con 4 intentos libres: ninguno de estos hace esperar.
      await fallar(auth, 4);
      expect((await estado(auth) as Bloqueada).esperaHasta, isNull);
      expect(await preferencias.obtener(clavePreferenciaEspera), isNull);
    });

    test('sin cuenta, entrar lanza FallaRegla', () async {
      final BaseDeDatos vacia = BaseDeDatos(NativeDatabase.memory());
      addTearDown(vacia.close);
      final RepositorioAutenticacionLocal sin = RepositorioAutenticacionLocal(
        RepositorioPreferenciaDrift(vacia, () => hora),
        const DerivadorPbkdf2Directo(),
        () => hora,
        iteraciones: 2,
      );

      await expectLater(sin.iniciarSesion(clave), throwsA(isA<FallaRegla>()));
    });

    test(
      'cerrar la sesión la bloquea pero no borra la cuenta ni el equipo',
      () async {
        final RepositorioEquipoDrift equipos = RepositorioEquipoDrift(
          db,
          () => 'equipo-1',
          () => hora,
        );
        await equipos.crear(
          nombre: 'Equipo Ejemplo',
          tipoJuego: TipoJuego.slowpitch,
        );
        final RepositorioAutenticacionLocal auth = abrir();
        await auth.iniciarSesion(clave);

        await auth.cerrarSesion();

        expect(await estado(auth), const Bloqueada(usuario: usuario));
        expect(
          (await equipos.observarActivo().first)?.nombre,
          'Equipo Ejemplo',
        );
        await auth.iniciarSesion(clave);
        expect(await estado(auth), const Abierta(usuario: usuario));
        // Cerrar sin sesión abierta tampoco falla.
        await auth.cerrarSesion();
        await auth.cerrarSesion();
      },
    );

    test('avisa de cada cambio de acceso', () async {
      final RepositorioAutenticacionLocal auth = abrir();
      final List<EstadoAcceso> vistos = <EstadoAcceso>[];
      final StreamSubscription<EstadoAcceso> sub = auth.observarAcceso().listen(
        vistos.add,
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      await expectLater(
        auth.iniciarSesion('mala'),
        throwsA(isA<FallaAcceso>()),
      );
      await auth.iniciarSesion(clave);
      await auth.cerrarSesion();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await sub.cancel();

      expect(vistos, <EstadoAcceso>[
        const Bloqueada(usuario: usuario),
        const Bloqueada(usuario: usuario, intentosFallidos: 1),
        const Abierta(usuario: usuario),
        const Bloqueada(usuario: usuario),
      ]);
    });

    test(
      'verifica con las iteraciones con que se guardó cada contraseña',
      () async {
        // La cuenta se creó con 2; un repositorio nuevo que usa 5 para las
        // contraseñas nuevas sigue pudiendo abrir la vieja.
        final RepositorioAutenticacionLocal subida = abrir(iteraciones: 5);

        await subida.iniciarSesion(clave);

        expect(await estado(subida), const Abierta(usuario: usuario));
      },
    );
  });

  group('cambiar la contraseña', () {
    late RepositorioAutenticacionLocal auth;

    setUp(() async {
      await abrir().crearCuenta(usuario: usuario, contrasena: clave);
      auth = abrir();
      await auth.iniciarSesion(clave);
    });

    test('pide la actual y deja de servir la vieja', () async {
      await auth.cambiarContrasena(actual: clave, nueva: 'otra-clave-2');

      final RepositorioAutenticacionLocal reabierta = abrir();
      await expectLater(
        reabierta.iniciarSesion(clave),
        throwsA(isA<FallaAcceso>()),
      );
      await reabierta.iniciarSesion('otra-clave-2');
      expect(await estado(reabierta), const Abierta(usuario: usuario));
    });

    test(
      'con la actual incorrecta no cambia nada y cuenta como fallo',
      () async {
        await expectLater(
          auth.cambiarContrasena(actual: 'mala', nueva: 'otra-clave-2'),
          throwsA(
            isA<FallaAcceso>().having(
              (FallaAcceso f) => f.intentosRestantes,
              'restantes',
              4,
            ),
          ),
        );

        await abrir().iniciarSesion(clave);
      },
    );

    test(
      'una contraseña nueva que no sirve se rechaza sin contar como fallo',
      () async {
        for (final String nueva in <String>['', '12345', 'x' * 65]) {
          await expectLater(
            auth.cambiarContrasena(actual: clave, nueva: nueva),
            throwsA(isA<FallaValidacion>()),
            reason: nueva,
          );
        }
        expect(await preferencias.obtener(clavePreferenciaFallos), isNull);
      },
    );

    test('no cambia el código de recuperación', () async {
      final String antes = (await preferencias.obtener(
        clavePreferenciaRecuperacion,
      ))!;

      await auth.cambiarContrasena(actual: clave, nueva: 'otra-clave-2');

      expect(await preferencias.obtener(clavePreferenciaRecuperacion), antes);
    });
  });

  group('recuperar con el código', () {
    late String codigo;

    setUp(() async {
      codigo = await abrir().crearCuenta(usuario: usuario, contrasena: clave);
    });

    test(
      'elige una contraseña nueva, abre la sesión y da un código nuevo',
      () async {
        final RepositorioAutenticacionLocal auth = abrir();

        final String nuevo = await auth.restablecerContrasena(
          codigo: codigo,
          nueva: 'clave-recuperada',
        );

        expect(await estado(auth), const Abierta(usuario: usuario));
        expect(nuevo, matches(RegExp(r'^[A-Z2-9]{4}(-[A-Z2-9]{4}){3}$')));
        expect(nuevo, isNot(codigo));
        // La contraseña vieja ya no sirve; la nueva, sí.
        final RepositorioAutenticacionLocal reabierta = abrir();
        await expectLater(
          reabierta.iniciarSesion(clave),
          throwsA(isA<FallaAcceso>()),
        );
        await reabierta.iniciarSesion('clave-recuperada');
      },
    );

    test('el código usado deja de servir; el nuevo sí', () async {
      final String nuevo = await abrir().restablecerContrasena(
        codigo: codigo,
        nueva: 'clave-recuperada',
      );

      await expectLater(
        abrir().restablecerContrasena(codigo: codigo, nueva: 'otra-mas-123'),
        throwsA(isA<FallaAcceso>()),
      );
      await abrir().restablecerContrasena(codigo: nuevo, nueva: 'otra-mas-123');
    });

    test(
      'acepta el código en minúsculas, sin guiones y con espacios',
      () async {
        final String escrito = codigo.toLowerCase().replaceAll('-', ' ');

        await abrir().restablecerContrasena(
          codigo: escrito,
          nueva: 'clave-recuperada',
        );
      },
    );

    test(
      'un código con mala forma se rechaza sin contar como intento',
      () async {
        final RepositorioAutenticacionLocal auth = abrir();

        await expectLater(
          auth.restablecerContrasena(
            codigo: 'ABCD-EFGH',
            nueva: 'clave-recuperada',
          ),
          throwsA(
            isA<FallaValidacion>().having(
              (FallaValidacion f) => f.campo,
              'campo',
              'codigo',
            ),
          ),
        );
        expect(await preferencias.obtener(clavePreferenciaFallos), isNull);
      },
    );

    test(
      'una contraseña nueva que no sirve se rechaza antes de probar el código',
      () async {
        await expectLater(
          abrir().restablecerContrasena(codigo: codigo, nueva: '123'),
          throwsA(
            isA<FallaValidacion>().having(
              (FallaValidacion f) => f.campo,
              'campo',
              'contrasena',
            ),
          ),
        );
        expect(await preferencias.obtener(clavePreferenciaFallos), isNull);
      },
    );

    test(
      'un código equivocado cuenta como intento y comparte la espera',
      () async {
        final RepositorioAutenticacionLocal auth = abrir();
        await fallar(auth, 3); // con la contraseña

        await expectLater(
          auth.restablecerContrasena(
            codigo: 'ABCD-EFGH-JKLM-NPQR',
            nueva: 'clave-recuperada',
          ),
          throwsA(
            isA<FallaAcceso>().having(
              (FallaAcceso f) => f.intentosRestantes,
              'restantes',
              1,
            ),
          ),
        );
        await expectLater(
          auth.restablecerContrasena(
            codigo: 'ABCD-EFGH-JKLM-NPQS',
            nueva: 'clave-recuperada',
          ),
          throwsA(
            isA<FallaAcceso>().having(
              (FallaAcceso f) => f.esperaHasta,
              'espera',
              hora.add(const Duration(seconds: 30)),
            ),
          ),
        );
        // En espera ni el código bueno sirve.
        await expectLater(
          auth.restablecerContrasena(codigo: codigo, nueva: 'clave-recuperada'),
          throwsA(isA<FallaAcceso>()),
        );
      },
    );

    test(
      'el código no abre la sesión por sí solo con la contraseña vieja',
      () async {
        // Entrar con el código tal cual como contraseña no funciona.
        await expectLater(
          abrir().iniciarSesion(codigo),
          throwsA(isA<FallaAcceso>()),
        );
      },
    );
  });

  group('código de recuperación nuevo', () {
    test('pide la contraseña y el anterior deja de servir', () async {
      final String viejo = await abrir().crearCuenta(
        usuario: usuario,
        contrasena: clave,
      );
      final RepositorioAutenticacionLocal auth = abrir();
      await auth.iniciarSesion(clave);

      await expectLater(
        auth.nuevoCodigoDeRecuperacion('mala'),
        throwsA(isA<FallaAcceso>()),
      );
      final String nuevo = await auth.nuevoCodigoDeRecuperacion(clave);

      expect(nuevo, isNot(viejo));
      await expectLater(
        abrir().restablecerContrasena(codigo: viejo, nueva: 'clave-recuperada'),
        throwsA(isA<FallaAcceso>()),
      );
      await abrir().restablecerContrasena(
        codigo: nuevo,
        nueva: 'clave-recuperada',
      );
    });
  });

  group('llave de la base de datos', () {
    /// La llave con la que se cifra la base: sin cuenta no hay; con cuenta solo
    /// la dan la contraseña o el código. Si no sale, se agota la espera.
    Future<List<int>?> llaveDe(RepositorioAutenticacionLocal r) =>
        r.esperarLlave().timeout(const Duration(milliseconds: 300));

    test('sin cuenta no hay llave (la base está en claro)', () async {
      expect(await abrir().esperarLlave(), isNull);
    });

    test(
      'con la cuenta bloqueada la base espera; la contraseña la abre',
      () async {
        final RepositorioAutenticacionLocal r = abrir();
        await r.crearCuenta(usuario: usuario, contrasena: clave);
        final List<int> alCrear = (await r.esperarLlave())!;
        expect(alCrear, hasLength(32));

        final RepositorioAutenticacionLocal reinicio = abrir();
        await expectLater(llaveDe(reinicio), throwsA(isA<TimeoutException>()));
        await fallar(reinicio, 1);
        await expectLater(llaveDe(reinicio), throwsA(isA<TimeoutException>()));

        await reinicio.iniciarSesion(clave);
        expect(await llaveDe(reinicio), alCrear);
      },
    );

    test('cambiar la contraseña conserva la misma llave', () async {
      final RepositorioAutenticacionLocal r = abrir();
      await r.crearCuenta(usuario: usuario, contrasena: clave);
      final List<int> original = (await r.esperarLlave())!;
      await r.cambiarContrasena(actual: clave, nueva: 'otra-clave-nueva');

      final RepositorioAutenticacionLocal reinicio = abrir();
      await reinicio.iniciarSesion('otra-clave-nueva');
      expect(await reinicio.esperarLlave(), original);
    });

    test(
      'el código de recuperación (viejo y nuevo) abre la misma llave',
      () async {
        final RepositorioAutenticacionLocal r = abrir();
        await r.crearCuenta(usuario: usuario, contrasena: clave);
        final List<int> original = (await r.esperarLlave())!;
        final String codigoNuevo = await r.nuevoCodigoDeRecuperacion(clave);

        final RepositorioAutenticacionLocal reinicio = abrir();
        final String despues = await reinicio.restablecerContrasena(
          codigo: codigoNuevo,
          nueva: 'clave-recuperada',
        );
        expect(await reinicio.esperarLlave(), original);
        // El código que devolvió esa recuperación también desenvuelve la llave.
        final RepositorioAutenticacionLocal otro = abrir();
        await otro.restablecerContrasena(
          codigo: despues,
          nueva: 'clave-final-1',
        );
        expect(await otro.esperarLlave(), original);
      },
    );

    test('la llave no queda en claro entre lo guardado', () async {
      final RepositorioAutenticacionLocal r = abrir();
      await r.crearCuenta(usuario: usuario, contrasena: clave);
      final String llaveBase64 = base64Url
          .encode((await r.esperarLlave())!)
          .replaceAll('=', '');
      for (final String pref in <String>[
        clavePreferenciaContrasena,
        clavePreferenciaRecuperacion,
      ]) {
        expect(await preferencias.obtener(pref), isNot(contains(llaveBase64)));
      }
    });

    test('si no se puede cifrar la base, no queda cuenta', () async {
      final RepositorioAutenticacionLocal r = RepositorioAutenticacionLocal(
        preferencias,
        const DerivadorPbkdf2Directo(),
        () => hora,
        iteraciones: 2,
        azar: Random(3),
        cifrarBase: (_) async => throw StateError('sin cifrado'),
      );
      await expectLater(
        r.crearCuenta(usuario: usuario, contrasena: clave),
        throwsA(isA<FallaDatos>()),
      );
      expect(await estado(abrir()), const SinCuenta());
    });
  });

  group('entrada rápida con el PIN del teléfono', () {
    test(
      'se activa con la contraseña, se recuerda y abre con la misma llave',
      () async {
        final AlmacenDeLlaveRapidaFalso telefono = AlmacenDeLlaveRapidaFalso();
        final RepositorioAutenticacionLocal r = abrir(rapida: telefono);
        await r.crearCuenta(usuario: usuario, contrasena: clave);
        final List<int> llave = (await r.esperarLlave())!;

        // Con una contraseña equivocada no se guarda nada.
        await expectLater(
          r.activarEntradaRapida('incorrecta'),
          throwsA(isA<FallaAcceso>()),
        );
        expect(telefono.guardada, isNull);

        expect(await r.activarEntradaRapida(clave), isTrue);
        expect(telefono.guardada, llave);
        expect(
          await estado(r),
          const Abierta(usuario: usuario, entradaRapida: true),
        );

        // Al abrir la app otra vez: bloqueada, con el botón del PIN.
        final RepositorioAutenticacionLocal reinicio = abrir(rapida: telefono);
        expect(
          await estado(reinicio),
          const Bloqueada(usuario: usuario, entradaRapida: true),
        );
        expect(await reinicio.entrarConDispositivo(), isTrue);
        expect(
          await estado(reinicio),
          const Abierta(usuario: usuario, entradaRapida: true),
        );
        expect(await reinicio.esperarLlave(), llave);
      },
    );

    test('si la persona cancela el PIN no se activa ni se abre nada', () async {
      final AlmacenDeLlaveRapidaFalso telefono = AlmacenDeLlaveRapidaFalso()
        ..cancelar = true;
      final RepositorioAutenticacionLocal r = abrir(rapida: telefono);
      await r.crearCuenta(usuario: usuario, contrasena: clave);

      expect(await r.activarEntradaRapida(clave), isFalse);
      expect(await estado(r), const Abierta(usuario: usuario));

      telefono.cancelar = false;
      await r.activarEntradaRapida(clave);
      final RepositorioAutenticacionLocal reinicio = abrir(rapida: telefono);
      telefono.cancelar = true;
      expect(await reinicio.entrarConDispositivo(), isFalse);
      expect(
        await estado(reinicio),
        const Bloqueada(usuario: usuario, entradaRapida: true),
      );
    });

    test(
      'si la llave se perdió se apaga sola y la contraseña sigue sirviendo',
      () async {
        final AlmacenDeLlaveRapidaFalso telefono = AlmacenDeLlaveRapidaFalso();
        final RepositorioAutenticacionLocal r = abrir(rapida: telefono);
        await r.crearCuenta(usuario: usuario, contrasena: clave);
        await r.activarEntradaRapida(clave);

        telefono.guardada = null; // el teléfono la invalidó
        final RepositorioAutenticacionLocal reinicio = abrir(rapida: telefono);
        await expectLater(
          reinicio.entrarConDispositivo(),
          throwsA(isA<FallaDatos>()),
        );
        expect(await estado(reinicio), const Bloqueada(usuario: usuario));

        await reinicio.iniciarSesion(clave);
        expect(await estado(reinicio), const Abierta(usuario: usuario));
      },
    );

    test(
      'desactivarla borra la llave; sin almacén no se puede activar',
      () async {
        final AlmacenDeLlaveRapidaFalso telefono = AlmacenDeLlaveRapidaFalso();
        final RepositorioAutenticacionLocal r = abrir(rapida: telefono);
        await r.crearCuenta(usuario: usuario, contrasena: clave);
        await r.activarEntradaRapida(clave);

        await r.desactivarEntradaRapida();

        expect(telefono.guardada, isNull);
        expect(await estado(r), const Abierta(usuario: usuario));
        await expectLater(r.entrarConDispositivo(), throwsA(isA<FallaRegla>()));

        final RepositorioAutenticacionLocal sin = abrir();
        await sin.iniciarSesion(clave);
        await expectLater(
          sin.activarEntradaRapida(clave),
          throwsA(isA<FallaNoDisponible>()),
        );
      },
    );

    test('un teléfono sin bloqueo de pantalla lo avisa', () async {
      final AlmacenDeLlaveRapidaFalso telefono = AlmacenDeLlaveRapidaFalso()
        ..noDisponible = true;
      final RepositorioAutenticacionLocal r = abrir(rapida: telefono);
      await r.crearCuenta(usuario: usuario, contrasena: clave);

      await expectLater(
        r.activarEntradaRapida(clave),
        throwsA(isA<FallaNoDisponible>()),
      );
      expect(await estado(r), const Abierta(usuario: usuario));
    });
  });
}
