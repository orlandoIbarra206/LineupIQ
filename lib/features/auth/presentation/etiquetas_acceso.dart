import '../../../core/domain/acceso.dart';
import '../../../core/errors/falla.dart';
import '../../../core/l10n/l10n.dart';

/// `0:30`, `5:00` o `1:00:00`: cuánto falta para poder volver a intentar.
String formatoEspera(Duration espera) {
  final int total = espera.inSeconds < 0 ? 0 : espera.inSeconds;
  final int horas = total ~/ 3600;
  final int minutos = (total % 3600) ~/ 60;
  final String segundos = '${total % 60}'.padLeft(2, '0');
  if (horas > 0) return '$horas:${'$minutos'.padLeft(2, '0')}:$segundos';
  return '$minutos:$segundos';
}

/// Lo que dice la pantalla cuando la contraseña (o el código) falla: cuánto hay
/// que esperar si ya se pasó de intentos, o cuántos quedan.
///
/// [ahora] es la hora actual, para el tiempo que falta. Devuelve `null` si
/// [falla] no es de acceso.
String? mensajeDeAcceso(
  AppLocalizations l10n,
  Object? falla,
  DateTime ahora, {
  bool esCodigo = false,
}) {
  if (falla is! FallaAcceso) return null;
  final DateTime? espera = falla.esperaHasta;
  if (espera != null && espera.isAfter(ahora)) {
    return l10n.errorEsperar(formatoEspera(espera.difference(ahora)));
  }
  return esCodigo
      ? l10n.errorCodigoIncorrecto(falla.intentosRestantes)
      : l10n.errorContrasenaIncorrecta(falla.intentosRestantes);
}

/// El mensaje de un error de la contraseña nueva, o `null` si sirve.
String? mensajeDeContrasena(AppLocalizations l10n, ErrorContrasena? error) =>
    switch (error) {
      ErrorContrasena.vacia => l10n.errorContrasenaVacia,
      ErrorContrasena.corta => l10n.errorContrasenaCorta,
      ErrorContrasena.larga => l10n.errorContrasenaLarga,
      null => null,
    };

/// Cómo leer un código en voz alta: letra por letra, con una pausa entre
/// grupos ("A B C D, E F G H").
String codigoParaLeer(String codigo) => codigo
    .split('-')
    .map((String grupo) => grupo.split('').join(' '))
    .join(', ');
