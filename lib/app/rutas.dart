/// Rutas de la aplicación.
abstract final class Rutas {
  static const String cargando = '/cargando';
  static const String error = '/error';

  /// Primer uso: crear la cuenta y el equipo. También la ve quien ya tenía
  /// equipo de una versión sin cuenta (solo crea la cuenta) o quien tiene cuenta
  /// y todavía no equipo (solo crea el equipo).
  static const String bienvenida = '/bienvenida';

  /// La app está bloqueada: pide la contraseña.
  static const String bloqueo = '/bloqueo';

  /// Elegir una contraseña nueva con el código de recuperación (para quien la
  /// olvidó). Se llega desde el bloqueo.
  static const String recuperar = '/recuperar';

  /// Muestra el código de recuperación recién generado, una sola vez.
  static const String codigo = '/codigo';
  static const String inicio = '/inicio';
  static const String juegos = '/juegos';
  static const String equipo = '/equipo';
  static const String stats = '/stats';
  static const String lineup = '/lineup';

  /// Alta de jugador (pantalla completa, sin barra inferior).
  static const String jugadorNuevo = '/equipo/jugador/nuevo';

  /// Perfil de un jugador con sus estadísticas (pantalla completa).
  static String jugadorPerfil(String id) => '/equipo/jugador/$id';

  /// Edición de un jugador (se abre desde su perfil).
  static String jugadorEditar(String id) => '/equipo/jugador/$id/editar';

  /// Alta de un juego (pantalla completa, sin barra inferior).
  static const String juegoNuevo = '/juegos/nuevo';

  /// Resumen de un juego. En juegos programados permite editarlo o cancelarlo.
  static String juegoDetalle(String id) => '/juegos/$id';

  static String juegoEditar(String id) => '/juegos/$id/editar';

  /// Captura en vivo de un juego en curso (pantalla completa, sin barra
  /// inferior).
  static String captura(String id) => '/juegos/$id/captura';

  /// Pantallas de apoyo del formulario de juego. Reciben su borrador por
  /// `extra` y devuelven el resultado al cerrarse; no tienen enlace directo.
  static const String asistencia = '/planificar/asistencia';
  static const String ordenAlBat = '/planificar/orden';

  /// Compartir el box score de un juego terminado como imagen o PDF (pantalla
  /// completa, sin barra inferior).
  static String exportar(String juegoId) => '/stats/exportar/$juegoId';

  /// Ajustes: sesión, equipo y preferencias (pantalla completa, sin barra
  /// inferior). Se abre desde Inicio.
  static const String ajustes = '/ajustes';

  /// Nombre y modalidad del equipo.
  static const String ajustesEquipo = '/ajustes/equipo';

  /// Cambiar la contraseña y generar otro código de recuperación.
  static const String ajustesSeguridad = '/ajustes/seguridad';

  /// Respaldo cifrado de todos los datos y exportación a hojas de cálculo.
  static const String ajustesDatos = '/ajustes/datos';

  /// Catálogo del sistema de diseño. Solo existe en modo debug.
  static const String galeria = '/galeria';
}
