import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/features/exportar/domain/pdf_box_score.dart';
import 'package:lineupiq/features/exportar/domain/textos_box_score.dart';
import 'package:lineupiq/features/juegos/domain/box_score.dart';

import '../../../support/box_score_de_ejemplo.dart';
import '../../../support/fuentes_pdf.dart';

/// Genera el PDF y devuelve también lo que el paquete imprimió: avisa por la
/// consola cuando no puede dibujar un carácter.
Future<(Uint8List, List<String>)> generar(
  DatosBoxScore datos,
  TextosBoxScore textos,
) async {
  final List<String> avisos = <String>[];
  final Uint8List bytes = await runZoned(
    () => generarPdfBoxScore(
      datos,
      textos,
      fuentesPdfDePrueba(),
      comprimir: false,
    ),
    zoneSpecification: ZoneSpecification(
      print: (Zone self, ZoneDelegate parent, Zone zone, String linea) =>
          avisos.add(linea),
    ),
  );
  return (bytes, avisos);
}

int paginas(Uint8List pdf) =>
    RegExp(r'/Type\s*/Page(?![a-z])')
        .allMatches(latin1.decode(pdf, allowInvalid: true))
        .length;

void main() {
  group('generarPdfBoxScore', () {
    test(
      'produce un PDF válido, de una página, para un juego normal',
      () async {
        final DatosBoxScore datos = datosDeEjemplo();
        final (Uint8List pdf, List<String> avisos) = await generar(
          datos,
          textosDeEjemplo(datos),
        );

        final String texto = latin1.decode(pdf, allowInvalid: true);
        expect(texto, startsWith('%PDF-'));
        expect(texto.trimRight(), endsWith('%%EOF'));
        expect(paginas(pdf), 1);
        expect(pdf.length, greaterThan(5000)); // lleva las fuentes incrustadas
        expect(avisos, isEmpty);
      },
    );

    test('la nota de golpeados y sacrificios va en el PDF', () async {
      final DatosBoxScore datos = datosDeEjemplo(conGolpeados: true);
      final TextosBoxScore textos = textosDeEjemplo(datos);
      expect(textos.notas, contains('Golpeados (HBP): Ana Ejemplo'));

      final (Uint8List pdf, List<String> avisos) = await generar(datos, textos);

      expect(paginas(pdf), 1);
      expect(avisos, isEmpty, reason: avisos.join('\n'));
      // Con la nota el PDF lleva más texto que sin ella.
      final DatosBoxScore sin = datosDeEjemplo();
      final Uint8List base = (await generar(sin, textosDeEjemplo(sin))).$1;
      expect(pdf.length, greaterThan(base.length));
    });

    test('acentos, eñes y la raya se dibujan sin avisos de fuente', () async {
      final DatosBoxScore datos = datosDeEjemplo();
      final TextosBoxScore textos = TextosBoxScore(
        titulo: 'Águilas del Pacífico 3 – 1 Cañeros',
        detalle: 'mié, 10 jun · 18:00 · Estadio "El Último Jonrón" · Temporada',
        resultado: 'Ganado',
        marcadorPorEntrada: 'Marcador por entrada',
        boxScore: 'Box score',
        bateador: 'Bateador',
        alBat: 'AB',
        hits: 'H',
        carreras: 'R',
        impulsadas: 'RBI',
        basesPorBolas: 'BB',
        ponches: 'K',
        total: 'T',
        totales: 'Totales',
        sinTurnos: 'Todavía no hay turnos anotados.',
        pie: 'Hecho con LineupIQ',
      );

      final (Uint8List _, List<String> avisos) = await generar(datos, textos);

      expect(avisos, isEmpty, reason: avisos.join('\n'));
    });

    test('con muchos bateadores sigue en más páginas, sin cortarse', () async {
      final DatosBoxScore base = datosDeEjemplo();
      final DatosBoxScore muchos = DatosBoxScore(
        juego: base.juego,
        nombreEquipo: base.nombreEquipo,
        marcador: base.marcador,
        entradas: base.entradas,
        ultimaEntrada: base.ultimaEntrada,
        lineas: base.lineas,
        bateadores: <LineaBateador>[
          for (int i = 1; i <= 80; i++)
            LineaBateador(
              nombre: 'Jugador número $i',
              alBat: 3,
              hits: 1,
              carreras: 0,
              impulsadas: 0,
              basesPorBolas: 0,
              ponches: 1,
            ),
        ],
        totales: base.totales,
        sinTurnos: false,
      );

      final (Uint8List pdf, List<String> _) = await generar(
        muchos,
        textosDeEjemplo(muchos),
      );

      expect(paginas(pdf), greaterThan(1));
    });

    test(
      'sin turnos genera el PDF con el aviso en lugar de la tabla',
      () async {
        final DatosBoxScore datos = datosDeEjemplo(conTurnos: false);
        final (Uint8List pdf, List<String> avisos) = await generar(
          datos,
          textosDeEjemplo(datos),
        );

        expect(datos.sinTurnos, isTrue);
        expect(paginas(pdf), 1);
        expect(avisos, isEmpty);
      },
    );

    test('el PDF comprimido es más chico que el sin comprimir', () async {
      final DatosBoxScore datos = datosDeEjemplo();
      final TextosBoxScore textos = textosDeEjemplo(datos);
      final Uint8List sin = (await generar(datos, textos)).$1;
      final Uint8List con = await generarPdfBoxScore(
        datos,
        textos,
        fuentesPdfDePrueba(),
      );

      expect(con.length, lessThan(sin.length));
    });
  });
}
