/// Texto que se muestra cuando no hay datos para un promedio.
const String sinDato = '—';

/// Da formato de béisbol a un promedio: tres decimales y sin cero inicial
/// (`.312`). Un valor de 1 o más conserva el entero (`1.000`, `1.143`).
/// `null` (sin datos) se muestra como "—", nunca como `.000`.
String formatearPromedio(double? valor) {
  if (valor == null) return sinDato;
  final String texto = valor.toStringAsFixed(3);
  return texto.startsWith('0') ? texto.substring(1) : texto;
}

/// Un cambio entre dos promedios con su signo (`+.024`, `−.012`). El signo
/// menos es el verdadero (U+2212) para que no se confunda con un guion.
/// Un cambio que se redondea a cero (`.000`) no lleva signo.
String formatearCambio(double cambio) {
  final String magnitud = formatearPromedio(cambio.abs());
  if (magnitud == '.000') return magnitud;
  return cambio > 0 ? '+$magnitud' : '−$magnitud';
}
