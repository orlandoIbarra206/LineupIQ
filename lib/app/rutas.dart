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

  /// Edición de un jugador. El perfil con estadísticas llegará en la fase 6f
  /// en `/equipo/jugador/:id`.
  static String jugadorEditar(String id) => '/equipo/jugador/$id/editar';

  /// Catálogo del sistema de diseño. Solo existe en modo debug.
  static const String galeria = '/galeria';
}
