import '../../../core/errors/falla.dart';
import '../../../core/l10n/l10n.dart';
import '../../auth/presentation/etiquetas_acceso.dart';

/// El mensaje de un fallo al usar la cuenta en la nube.
String mensajeDeNube(AppLocalizations l10n, Falla falla, DateTime ahora) {
  if (falla is FallaNube) {
    return switch (falla.motivo) {
      MotivoNube.sinInternet => l10n.errorNubeSinInternet,
      MotivoNube.correoEnUso => l10n.errorNubeCorreoEnUso,
      MotivoNube.correoInvalido => l10n.errorNubeCorreoInvalido,
      MotivoNube.credenciales => l10n.errorNubeCredenciales,
      MotivoNube.contrasenaDebil => l10n.errorNubeContrasenaDebil,
      MotivoNube.demasiadosIntentos => l10n.errorNubeDemasiados,
      MotivoNube.sinSesion => l10n.errorNubeSinSesion,
      MotivoNube.otro => l10n.errorNubeOtro,
    };
  }
  // La contraseña de la app (al conectar una cuenta que ya existía).
  return mensajeDeAcceso(l10n, falla, ahora) ?? l10n.errorNubeOtro;
}

/// Validación sencilla: algo, una arroba, un dominio con punto.
bool esCorreo(String texto) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(texto.trim());
