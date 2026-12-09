import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/app/proveedores.dart';
import 'package:lineupiq/core/data/base_de_datos.dart';
import 'package:lineupiq/core/data/datos_del_telefono.dart';
import 'package:lineupiq/core/data/repositorio_preferencia_drift.dart';
import 'package:lineupiq/core/domain/nube.dart';
import 'package:lineupiq/core/errors/falla.dart';
import 'package:lineupiq/design_system/design_system.dart';

import '../../support/app_de_pruebas.dart';

const ValueKey<String> campoCorreo = ValueKey<String>('correo-cuenta');
const ValueKey<String> campoContrasena = ValueKey<String>('contrasena-cuenta');
const ValueKey<String> botonPrincipal = ValueKey<String>('crear-cuenta');

class DatosDelTelefonoFalso implements DatosDelTelefono {
  int borrados = 0;

  @override
  Future<void> borrarTodo() async => borrados++;
}

Future<void> escribir(WidgetTester tester, Key campo, String texto) async {
  await tester.ensureVisible(find.byKey(campo));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(of: find.byKey(campo), matching: find.byType(EditableText)),
    texto,
  );
  await tester.pump();
}

Future<void> iniciarSesion(
  WidgetTester tester,
  String correo,
  String contrasena,
) async {
  await tester.tap(find.text('Iniciar sesión').first);
  await tester.pumpAndSettle();
  await escribir(tester, campoCorreo, correo);
  await escribir(tester, campoContrasena, contrasena);
  await tester.tap(find.byKey(botonPrincipal));
  await esperarDatos(tester);
  await esperarDatos(tester);
}

void main() {
  group('iniciar sesión en un teléfono nuevo', () {
    testApp('baja el equipo de la nube y abre la app', (tester) async {
      final BaseDeDatos db = await abrirApp(
        tester,
        acceso: AccesoInicial.sinCuenta,
      );
      await nubeDePrueba.registrar(
        correo: 'ana@ejemplo.com',
        contrasena: 'clave-segura-1',
        nombre: 'Ana',
      );
      await nubeDePrueba.salir();
      almacenNubeDePrueba.datos['equipos'] = <String, Map<String, Object?>>{
        'e1': <String, Object?>{
          'id': 'e1',
          'creadoEn': 1,
          'actualizadoEn': 1,
          'eliminadoEn': null,
          'nombre': 'Halcones de la nube',
          'tipoJuego': 'SLOWPITCH',
        },
      };

      await iniciarSesion(tester, 'ana@ejemplo.com', 'clave-segura-1');

      expect(find.byType(LiqNavBar), findsOneWidget);
      expect(find.text('Halcones de la nube'), findsOneWidget);
      final List<EquipoFila> equipos = (await tester.runAsync(
        () => db.select(db.equipos).get(),
      ))!;
      expect(equipos.single.id, 'e1');
    });

    testApp('con la contraseña equivocada avisa y no crea nada', (
      tester,
    ) async {
      final BaseDeDatos db = await abrirApp(
        tester,
        acceso: AccesoInicial.sinCuenta,
      );

      await iniciarSesion(tester, 'nadie@ejemplo.com', 'clave-segura-1');

      expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
      expect(
        await tester.runAsync(() => db.select(db.preferencias).get()),
        isEmpty,
      );
    });

    testApp('sin internet lo dice', (tester) async {
      await abrirApp(tester, acceso: AccesoInicial.sinCuenta);
      nubeDePrueba.falla = const FallaNube(MotivoNube.sinInternet, 'x');

      await iniciarSesion(tester, 'ana@ejemplo.com', 'clave-segura-1');

      expect(find.textContaining('No hay conexión a internet'), findsOneWidget);
    });
  });

  group('Ajustes', () {
    Future<void> irAAjustes(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey<String>('abrir-ajustes')));
      await tester.pumpAndSettle();
    }

    testApp('una cuenta solo del teléfono se puede conectar y sube todo', (
      tester,
    ) async {
      await abrirApp(tester, conEquipo: true);
      await irAAjustes(tester);

      await tocarConScroll(
        tester,
        find.byKey(const ValueKey<String>('conectar-nube')),
      );
      await tester.pumpAndSettle();
      await escribir(
        tester,
        const ValueKey<String>('correo-conectar'),
        'ana@ejemplo.com',
      );
      await escribir(
        tester,
        const ValueKey<String>('contrasena-conectar'),
        contrasenaDePrueba,
      );
      await tocarConScroll(
        tester,
        find.byKey(const ValueKey<String>('conectar-nube')),
      );
      await esperarDatos(tester);
      await esperarDatos(tester);

      expect(nubeDePrueba.cuentas.keys, <String>['ana@ejemplo.com']);
      expect(almacenNubeDePrueba.datos['equipos'], hasLength(1));
      expect(find.text('ana@ejemplo.com'), findsOneWidget);
    });

    testApp('salir sin señal no borra nada; con señal, sí', (tester) async {
      final DatosDelTelefonoFalso datos = DatosDelTelefonoFalso();
      final BaseDeDatos db = await abrirApp(
        tester,
        conEquipo: true,
        overrides: <Override>[
          datosDelTelefonoProvider.overrideWithValue(datos),
        ],
      );
      await nubeDePrueba.registrar(
        correo: 'ana@ejemplo.com',
        contrasena: contrasenaDePrueba,
        nombre: 'Ana',
      );
      await ejecutarEnBase<void>(
        tester,
        () => RepositorioPreferenciaDrift(
          db,
          DateTime.now,
        ).guardar(clavePreferenciaCorreo, 'ana@ejemplo.com'),
      );
      await irAAjustes(tester);

      Future<void> salir() async {
        await tocarConScroll(
          tester,
          find.byKey(const ValueKey<String>('salir-cuenta')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Salir'));
        await esperarDatos(tester);
        await esperarDatos(tester);
      }

      almacenNubeDePrueba.confirma = false;
      await salir();
      expect(datos.borrados, 0);
      expect(find.textContaining('No hay conexión a internet'), findsOneWidget);

      almacenNubeDePrueba.confirma = true;
      await salir();
      expect(datos.borrados, 1);
      expect(nubeDePrueba.correoActual, isNull);
    });
  });
}
