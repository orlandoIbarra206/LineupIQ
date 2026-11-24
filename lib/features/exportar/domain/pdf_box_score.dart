import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../juegos/domain/box_score.dart';
import 'textos_box_score.dart';

/// Las fuentes del PDF (Roboto estática: regular y negrita) como bytes de TTF.
///
/// El PDF lleva sus fuentes incrustadas para que se vea igual en cualquier
/// visor y soporte acentos, eñes y símbolos como la raya (–).
final class FuentesPdf {
  const FuentesPdf({required this.regular, required this.negrita});

  final ByteData regular;
  final ByteData negrita;
}

/// Genera el PDF del box score de un juego en tamaño carta.
///
/// Es una hoja pensada para guardarse o imprimirse (fondo blanco, tinta
/// oscura), no una copia de la pantalla. Todo viene de [datos] y [textos]: no
/// se calcula ni se inventa nada aquí. Con [comprimir] en `false` el contenido
/// queda legible dentro del archivo (útil en pruebas).
Future<Uint8List> generarPdfBoxScore(
  DatosBoxScore datos,
  TextosBoxScore textos,
  FuentesPdf fuentes, {
  bool comprimir = true,
}) async {
  final pw.Document documento = pw.Document(
    compress: comprimir,
    title: textos.titulo,
    author: 'LineupIQ',
    creator: 'LineupIQ',
  );

  const PdfColor tinta = PdfColor.fromInt(0xFF1C2430);
  const PdfColor tenue = PdfColor.fromInt(0xFF6B7683);
  const PdfColor linea = PdfColor.fromInt(0xFFD5DAE0);
  const PdfColor acento = PdfColor.fromInt(0xFF9A6A24);

  final pw.Font regular = pw.Font.ttf(fuentes.regular);
  final pw.Font negrita = pw.Font.ttf(fuentes.negrita);
  final pw.TextStyle base = pw.TextStyle(
    font: regular,
    fontSize: 10,
    color: tinta,
  );
  final pw.TextStyle fuerte = base.copyWith(font: negrita);
  final pw.TextStyle chico = base.copyWith(fontSize: 8, color: tenue);

  pw.Widget titulo(String texto) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 18, bottom: 6),
    child: pw.Text(
      texto.toUpperCase(),
      style: chico.copyWith(font: negrita, letterSpacing: 1),
    ),
  );

  pw.Widget celda(
    String texto, {
    pw.TextStyle? estilo,
    pw.Alignment alineacion = pw.Alignment.center,
  }) => pw.Container(
    alignment: alineacion,
    padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 4),
    child: pw.Text(texto, style: estilo ?? base),
  );

  const pw.BoxDecoration separador = pw.BoxDecoration(
    border: pw.Border(bottom: pw.BorderSide(color: linea, width: 0.6)),
  );

  // Marcador por entrada: una columna por entrada y la del total.
  final pw.Widget marcadorPorEntrada = pw.Table(
    columnWidths: <int, pw.TableColumnWidth>{
      0: const pw.FlexColumnWidth(3),
      for (int i = 1; i <= datos.entradas; i++)
        i: const pw.FixedColumnWidth(26),
      datos.entradas + 1: const pw.FixedColumnWidth(34),
    },
    children: <pw.TableRow>[
      pw.TableRow(
        decoration: separador,
        children: <pw.Widget>[
          celda('', estilo: chico),
          for (int e = 1; e <= datos.entradas; e++) celda('$e', estilo: chico),
          celda(textos.total, estilo: chico),
        ],
      ),
      for (final LineaEntradas l in datos.lineas)
        pw.TableRow(
          decoration: l == datos.lineas.last ? null : separador,
          children: <pw.Widget>[
            celda(
              l.nombre.isEmpty ? '—' : l.nombre,
              estilo: fuerte,
              alineacion: pw.Alignment.centerLeft,
            ),
            for (int e = 1; e <= datos.entradas; e++)
              celda(e > datos.ultimaEntrada ? '–' : '${l.porEntrada[e] ?? 0}'),
            celda('${l.total}', estilo: fuerte),
          ],
        ),
    ],
  );

  pw.TableRow filaBateador(
    LineaBateador l,
    String nombre, {
    bool totales = false,
  }) {
    final pw.TextStyle estilo = totales ? fuerte.copyWith(color: acento) : base;
    return pw.TableRow(
      decoration: totales ? null : separador,
      children: <pw.Widget>[
        celda(
          nombre,
          estilo: totales ? estilo : fuerte,
          alineacion: pw.Alignment.centerLeft,
        ),
        celda('${l.alBat}', estilo: estilo),
        celda('${l.hits}', estilo: estilo),
        celda('${l.carreras}', estilo: estilo),
        celda('${l.impulsadas}', estilo: estilo),
        celda('${l.basesPorBolas}', estilo: estilo),
        celda('${l.ponches}', estilo: estilo),
      ],
    );
  }

  final pw.Widget tablaBoxScore = pw.Table(
    columnWidths: <int, pw.TableColumnWidth>{
      0: const pw.FlexColumnWidth(3),
      for (int i = 1; i <= 6; i++) i: const pw.FixedColumnWidth(38),
    },
    children: <pw.TableRow>[
      pw.TableRow(
        decoration: separador,
        children: <pw.Widget>[
          celda(
            textos.bateador.toUpperCase(),
            estilo: chico,
            alineacion: pw.Alignment.centerLeft,
          ),
          celda(textos.alBat, estilo: chico),
          celda(textos.hits, estilo: chico),
          celda(textos.carreras, estilo: chico),
          celda(textos.impulsadas, estilo: chico),
          celda(textos.basesPorBolas, estilo: chico),
          celda(textos.ponches, estilo: chico),
        ],
      ),
      for (final LineaBateador l in datos.bateadores) filaBateador(l, l.nombre),
      filaBateador(datos.totales, textos.totales, totales: true),
    ],
  );

  documento.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: const pw.EdgeInsets.all(44),
      footer: (pw.Context contexto) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(textos.pie, style: chico),
      ),
      build: (pw.Context contexto) => <pw.Widget>[
        pw.Text('LINEUPIQ', style: chico.copyWith(letterSpacing: 2)),
        pw.SizedBox(height: 6),
        pw.Text(textos.titulo, style: fuerte.copyWith(fontSize: 22)),
        pw.SizedBox(height: 4),
        pw.Text(textos.detalle, style: chico.copyWith(fontSize: 10)),
        if (textos.resultado.isNotEmpty) ...<pw.Widget>[
          pw.SizedBox(height: 6),
          pw.Text(
            textos.resultado,
            style: fuerte.copyWith(fontSize: 12, color: acento),
          ),
        ],
        titulo(textos.marcadorPorEntrada),
        marcadorPorEntrada,
        titulo(textos.boxScore),
        if (datos.sinTurnos)
          pw.Text(textos.sinTurnos, style: base.copyWith(color: tenue))
        else ...<pw.Widget>[
          tablaBoxScore,
          if (textos.notas.isNotEmpty) ...<pw.Widget>[
            pw.SizedBox(height: 6),
            pw.Text(textos.notas, style: chico.copyWith(fontSize: 9)),
          ],
        ],
      ],
    ),
  );

  return documento.save();
}
