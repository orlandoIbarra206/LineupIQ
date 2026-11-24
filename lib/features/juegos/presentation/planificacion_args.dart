import '../../../core/domain/entidades.dart';

/// Datos que recibe la pantalla de asistencia.
final class AsistenciaArgs {
  const AsistenciaArgs({required this.jugadores, required this.presentes});

  /// Todos los jugadores activos del equipo.
  final List<Jugador> jugadores;

  /// Ids de quienes están marcados como presentes.
  final Set<String> presentes;
}

/// Datos que recibe la pantalla del orden al bat.
final class OrdenArgs {
  const OrdenArgs({
    required this.jugadores,
    required this.presentes,
    required this.orden,
    required this.maximo,
  });

  final List<Jugador> jugadores;
  final Set<String> presentes;

  /// Ids en orden de bateo.
  final List<String> orden;

  /// Máximo de bateadores del juego.
  final int maximo;
}
