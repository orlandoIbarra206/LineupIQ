import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/core/data/almacen_llave_rapida_segura.dart';
import 'package:lineupiq/core/errors/falla.dart';

/// La traducción de lo que dice el teléfono al pedir el PIN: cancelar no es un
/// error, un teléfono sin bloqueo de pantalla se explica y lo demás es una falla
/// de datos. Se prueba contra el canal real del plugin, sin Android.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel canal = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );
  final Map<String, String> guardado = <String, String>{};
  PlatformException? aLanzar;

  setUp(() {
    guardado.clear();
    aLanzar = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(canal, (MethodCall llamada) async {
          final PlatformException? error = aLanzar;
          if (error != null) throw error;
          final Map<Object?, Object?> args =
              llamada.arguments as Map<Object?, Object?>;
          switch (llamada.method) {
            case 'write':
              guardado[args['key']! as String] = args['value']! as String;
              return null;
            case 'read':
              return guardado[args['key']! as String];
            case 'delete':
              guardado.remove(args['key']! as String);
              return null;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(canal, null);
  });

  final List<int> llave = List<int>.generate(32, (int i) => i * 7 % 256);

  PlatformException cancelacion(int codigo) => PlatformException(
    code: 'Exception encountered',
    message:
        'Biometric authentication error [$codigo]: Authentication canceled',
  );

  test('guarda la llave y la devuelve igual', () async {
    final AlmacenDeLlaveRapidaSegura almacen = AlmacenDeLlaveRapidaSegura();

    expect(await almacen.guardar(llave), isTrue);
    expect(await almacen.leer(), llave);
    // Lo guardado es texto, no los bytes tal cual.
    expect(guardado.values.single, isNot(contains(llave.join())));
  });

  test(
    'cerrar el cuadro del PIN (códigos 5, 10 y 13) no es un error',
    () async {
      final AlmacenDeLlaveRapidaSegura almacen = AlmacenDeLlaveRapidaSegura();

      for (final int codigo in <int>[5, 10, 13]) {
        aLanzar = cancelacion(codigo);
        expect(
          await almacen.guardar(llave),
          isFalse,
          reason: 'guardar $codigo',
        );
        expect(await almacen.leer(), isNull, reason: 'leer $codigo');
      }
    },
  );

  test('en iOS, cancelar (-128) tampoco es un error', () async {
    final AlmacenDeLlaveRapidaSegura almacen = AlmacenDeLlaveRapidaSegura();
    aLanzar = PlatformException(
      code: '-128',
      message: 'The operation couldn’t be completed. (OSStatus error -128.)',
    );

    expect(await almacen.guardar(llave), isFalse);
    expect(await almacen.leer(), isNull);
  });

  test('un teléfono sin bloqueo de pantalla o muy viejo se explica', () async {
    final AlmacenDeLlaveRapidaSegura almacen = AlmacenDeLlaveRapidaSegura();
    aLanzar = PlatformException(
      code: 'Exception encountered',
      message: 'BIOMETRIC_UNAVAILABLE: Device has no PIN, pattern, password',
    );

    await expectLater(
      almacen.guardar(llave),
      throwsA(isA<FallaNoDisponible>()),
    );
  });

  test('si la llave ya no existe, leerla es una falla de datos', () async {
    final AlmacenDeLlaveRapidaSegura almacen = AlmacenDeLlaveRapidaSegura();

    await expectLater(almacen.leer(), throwsA(isA<FallaDatos>()));
  });

  test('cualquier otro error del teléfono es una falla de datos', () async {
    final AlmacenDeLlaveRapidaSegura almacen = AlmacenDeLlaveRapidaSegura();
    aLanzar = PlatformException(
      code: 'Exception encountered',
      message: 'Key permanently invalidated',
    );

    await expectLater(almacen.guardar(llave), throwsA(isA<FallaDatos>()));
    await expectLater(almacen.leer(), throwsA(isA<FallaDatos>()));
    await expectLater(almacen.borrar(), throwsA(isA<FallaDatos>()));
  });

  test('un texto guardado que no es base64 se trata como dañado', () async {
    final AlmacenDeLlaveRapidaSegura almacen = AlmacenDeLlaveRapidaSegura();
    guardado['llave_de_la_base'] = '***no es base64***';

    await expectLater(almacen.leer(), throwsA(isA<FallaDatos>()));
  });

  test('borrar quita la llave', () async {
    final AlmacenDeLlaveRapidaSegura almacen = AlmacenDeLlaveRapidaSegura();
    await almacen.guardar(llave);

    await almacen.borrar();

    expect(guardado, isEmpty);
  });
}
