import 'enums.dart';

/// Genera identificadores únicos (UUID). Se inyecta para poder fijarlos en
/// las pruebas.
typedef IdGenerador = String Function();

/// Hora actual. Se inyecta para poder fijarla en las pruebas.
typedef Reloj = DateTime Function();

final class Equipo {
  const Equipo({
    required this.id,
    required this.nombre,
    required this.tipoJuego,
  });

  final String id;
  final String nombre;

  /// Modalidad por defecto de los juegos nuevos del equipo.
  final TipoJuego tipoJuego;
}

final class Jugador {
  const Jugador({
    required this.id,
    required this.equipoId,
    required this.nombre,
    required this.posicion,
    this.numero,
  });

  final String id;
  final String equipoId;
  final String nombre;

  /// Código de posición (por ejemplo "SS", "CF"). Se tipará en la fase 6c.
  final String posicion;
  final int? numero;
}

final class Temporada {
  const Temporada({
    required this.id,
    required this.equipoId,
    required this.nombre,
    required this.activa,
  });

  final String id;
  final String equipoId;
  final String nombre;
  final bool activa;
}

/// Datos para crear un juego. El estado inicial siempre es "Programado".
final class NuevoJuego {
  const NuevoJuego({
    required this.equipoId,
    required this.categoria,
    required this.tipoJuego,
    required this.rival,
    required this.fechaHora,
    this.temporadaId,
    this.lugar,
    this.somosLocales = true,
    this.entradasProgramadas = 7,
    this.bateadoresEnOrden = 9,
  });

  final String equipoId;
  final CategoriaJuego categoria;
  final TipoJuego tipoJuego;
  final String rival;
  final DateTime fechaHora;
  final String? temporadaId;
  final String? lugar;
  final bool somosLocales;
  final int entradasProgramadas;
  final int bateadoresEnOrden;
}

final class Juego {
  const Juego({
    required this.id,
    required this.equipoId,
    required this.categoria,
    required this.tipoJuego,
    required this.rival,
    required this.fechaHora,
    required this.estado,
    required this.somosLocales,
    required this.entradasProgramadas,
    required this.bateadoresEnOrden,
    this.temporadaId,
    this.lugar,
    this.iniciadoEn,
    this.finalizadoEn,
  });

  final String id;
  final String equipoId;
  final String? temporadaId;
  final CategoriaJuego categoria;
  final TipoJuego tipoJuego;
  final String rival;
  final DateTime fechaHora;
  final String? lugar;
  final EstadoJuego estado;

  /// Si somos locales bateamos en la baja; si no, en la alta.
  final bool somosLocales;
  final int entradasProgramadas;
  final int bateadoresEnOrden;
  final DateTime? iniciadoEn;
  final DateTime? finalizadoEn;

  /// Mitad de la entrada en la que bateamos.
  Mitad get nuestraMitad => somosLocales ? Mitad.baja : Mitad.alta;
}

/// Orden al bat de un juego.
final class Alineacion {
  const Alineacion({
    required this.id,
    required this.juegoId,
    required this.jugadorIds,
  });

  final String id;
  final String juegoId;

  /// Ids de jugador en orden de bateo (el primero batea primero).
  final List<String> jugadorIds;
}

/// Qué le pasó a un corredor (o al bateador) en una jugada.
final class MovimientoCorredor {
  const MovimientoCorredor({
    required this.jugadorId,
    required this.desde,
    required this.hasta,
  });

  final String jugadorId;
  final UbicacionCorredor desde;
  final UbicacionCorredor hasta;
}

/// Datos de un turno al bat por registrar. La secuencia la asigna el
/// repositorio.
final class NuevoEventoTurno {
  const NuevoEventoTurno({
    required this.juegoId,
    required this.jugadorId,
    required this.resultado,
    required this.entrada,
    required this.mitad,
    required this.outsAntes,
    required this.outsGenerados,
    required this.carrerasAnotadas,
    required this.carrerasImpulsadas,
    required this.movimientos,
  });

  final String juegoId;
  final String jugadorId;
  final TipoResultado resultado;
  final int entrada;
  final Mitad mitad;
  final int outsAntes;
  final int outsGenerados;
  final int carrerasAnotadas;
  final int carrerasImpulsadas;
  final List<MovimientoCorredor> movimientos;
}

final class EventoTurno {
  const EventoTurno({
    required this.id,
    required this.secuencia,
    required this.marcaTiempo,
    required this.juegoId,
    required this.jugadorId,
    required this.resultado,
    required this.entrada,
    required this.mitad,
    required this.outsAntes,
    required this.outsGenerados,
    required this.carrerasAnotadas,
    required this.carrerasImpulsadas,
    required this.movimientos,
  });

  final String id;

  /// Posición del evento dentro del juego (1, 2, 3…). No se reutiliza aunque
  /// se deshaga un evento.
  final int secuencia;
  final DateTime marcaTiempo;
  final String juegoId;
  final String jugadorId;
  final TipoResultado resultado;
  final int entrada;
  final Mitad mitad;
  final int outsAntes;
  final int outsGenerados;
  final int carrerasAnotadas;
  final int carrerasImpulsadas;
  final List<MovimientoCorredor> movimientos;
}

/// Carreras del rival en una entrada.
final class CarreraRival {
  const CarreraRival({
    required this.juegoId,
    required this.entrada,
    required this.carreras,
  });

  final String juegoId;
  final int entrada;
  final int carreras;
}
