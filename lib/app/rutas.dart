/// Rutas de la aplicación.
abstract final class Rutas {
  static const String cargando = '/cargando';
  static const String error = '/error';
  static const String bienvenida = '/bienvenida';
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

  /// Catálogo del sistema de diseño. Solo existe en modo debug.
  static const String galeria = '/galeria';
}
