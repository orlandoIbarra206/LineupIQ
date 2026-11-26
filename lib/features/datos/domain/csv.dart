/// Archivos CSV (valores separados por comas) que abren Excel, Hojas de cálculo
/// de Google y Numbers.
abstract final class Csv {
  /// Marca de orden de bytes de UTF-8: sin ella Excel lee mal los acentos y las
  /// eñes.
  static const String marcaUtf8 = '﻿';

  /// Un archivo completo: [encabezados] y [filas], con saltos de línea de
  /// Windows (los que espera Excel) y la marca de UTF-8 al inicio.
  static String armar(List<String> encabezados, Iterable<List<Object?>> filas) {
    final StringBuffer salida = StringBuffer(marcaUtf8);
    salida
      ..write(_linea(encabezados))
      ..write('\r\n');
    for (final List<Object?> fila in filas) {
      salida
        ..write(_linea(fila))
        ..write('\r\n');
    }
    return salida.toString();
  }

  static String _linea(List<Object?> celdas) => celdas.map(celda).join(',');

  /// Una celda: vacía si es `null`; los números tal cual; el texto entre
  /// comillas si trae comas, comillas o saltos de línea.
  ///
  /// Un texto que empieza con `=`, `+`, `-` o `@` se abriría como **fórmula** en
  /// una hoja de cálculo (un nombre de jugador escrito así podría ejecutar algo
  /// al abrir el archivo): se le antepone una comilla simple para que sea texto.
  static String celda(Object? valor) {
    if (valor == null) return '';
    if (valor is num) return valor.toString();
    String texto = valor.toString();
    if (texto.isNotEmpty && '=+-@\t\r'.contains(texto[0])) texto = "'$texto";
    final bool pideComillas =
        texto.contains(',') ||
        texto.contains('"') ||
        texto.contains('\n') ||
        texto.contains('\r');
    return pideComillas ? '"${texto.replaceAll('"', '""')}"' : texto;
  }
}
