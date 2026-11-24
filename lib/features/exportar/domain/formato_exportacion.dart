import '../../juegos/domain/box_score.dart';

/// En qué formato se comparte el box score.
enum FormatoExportacion {
  /// Una imagen PNG, pensada para mandarla por WhatsApp.
  imagen(extension: 'png', tipoMime: 'image/png'),

  /// Una hoja PDF tamaño carta, para guardar o imprimir.
  pdf(extension: 'pdf', tipoMime: 'application/pdf');

  const FormatoExportacion({required this.extension, required this.tipoMime});

  /// Extensión del archivo, sin punto.
  final String extension;
  final String tipoMime;
}

/// El nombre del archivo que recibe la otra app: `box-score-cuervos-2026-06-06.png`.
///
/// Solo letras sin acento, números y guiones, para que cualquier app (y
/// sistema de archivos) lo acepte.
String nombreArchivoBoxScore(DatosBoxScore datos, FormatoExportacion formato) {
  final DateTime f = datos.juego.fechaHora.toLocal();
  String dos(int n) => n.toString().padLeft(2, '0');
  final String fecha = '${f.year}-${dos(f.month)}-${dos(f.day)}';
  final String rival = _simplificar(datos.juego.rival);
  return 'box-score-${rival.isEmpty ? 'juego' : rival}-$fecha.${formato.extension}';
}

/// Minúsculas, sin acentos, y todo lo que no sea letra o número como guion.
String _simplificar(String texto) {
  const String con = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  const String sin = 'aaaaaeeeeiiiiooooouuuunc';
  final StringBuffer salida = StringBuffer();
  for (final int rune in texto.toLowerCase().runes) {
    final String c = String.fromCharCode(rune);
    final int i = con.indexOf(c);
    salida.write(i >= 0 ? sin[i] : c);
  }
  return salida
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}
