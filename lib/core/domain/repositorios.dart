import 'acceso.dart';
import 'entidades.dart';
import 'enums.dart';

/// Contratos de acceso a datos. El dominio y la presentación solo conocen
/// estas interfaces; la implementación (Drift) vive en `core/data`.
///
/// Los métodos de escritura lanzan una `Falla` (ver `core/errors`).
abstract interface class EquipoRepositorio {
  /// El equipo activo (en v1 hay uno solo), o `null` si aún no se creó.
  Stream<Equipo?> observarActivo();

  Future<Equipo> crear({required String nombre, required TipoJuego tipoJuego});

  /// Cambia el nombre y la modalidad por defecto del equipo [id]. Los juegos
  /// que ya existen conservan su modalidad. Lanza `FallaValidacion` si el
  /// nombre no sirve y `FallaNoEncontrado` si el equipo no existe.
  Future<Equipo> actualizar({
    required String id,
    required String nombre,
    required TipoJuego tipoJuego,
  });
}

abstract interface class JugadorRepositorio {
  Stream<List<Jugador>> observarPorEquipo(String equipoId);

  /// Como [observarPorEquipo] pero incluye a quienes se dieron de baja: sus
  /// turnos ya anotados siguen en los juegos y necesitan su nombre.
  Stream<List<Jugador>> observarTodosPorEquipo(String equipoId);

  /// Lanza `FallaNoEncontrado` si no existe o fue eliminado.
  Future<Jugador> obtener(String jugadorId);

  Future<Jugador> crear({
    required String equipoId,
    required String nombre,
    required Posicion posicion,
    int? numero,
  });

  Future<void> actualizar(Jugador jugador);

  /// Borrado lógico: el jugador deja de listarse pero sus turnos se conservan.
  Future<void> eliminar(String jugadorId);
}

abstract interface class JuegoRepositorio {
  Stream<List<Juego>> observarPorEquipo(String equipoId);
  Stream<Juego?> observar(String juegoId);
  Future<Juego> obtener(String juegoId);

  Future<Juego> crear(NuevoJuego datos);

  /// Crea un juego programado junto con su asistencia y su orden al bat, todo
  /// o nada. El orden solo puede incluir a jugadores que asisten.
  Future<Juego> programar(
    NuevoJuego datos, {
    required Map<String, bool> asistencia,
    required List<String> orden,
  });

  /// Edita un juego programado y reemplaza su asistencia y orden al bat, todo
  /// o nada.
  Future<void> reprogramar(
    Juego juego, {
    required Map<String, bool> asistencia,
    required List<String> orden,
  });

  /// Solo se puede editar un juego programado.
  Future<void> actualizar(Juego juego);

  /// Valida la transición con [EstadoJuego.puedePasarA].
  Future<Juego> cambiarEstado(String juegoId, EstadoJuego destino);

  /// Presencia de cada jugador en el juego (clave = id de jugador).
  Future<Map<String, bool>> obtenerAsistencia(String juegoId);
  Future<void> guardarAsistencia(String juegoId, Map<String, bool> presencia);

  Future<Alineacion?> obtenerAlineacion(String juegoId);

  /// Reemplaza el orden al bat completo.
  Future<Alineacion> guardarAlineacion(String juegoId, List<String> jugadorIds);
}

abstract interface class TemporadaRepositorio {
  /// La temporada activa del equipo. Si no hay ninguna, crea una con
  /// [nombrePorDefecto].
  Future<Temporada> obtenerOCrearActiva(
    String equipoId, {
    required String nombrePorDefecto,
  });
}

abstract interface class EventoRepositorio {
  /// Eventos vigentes (sin los deshechos) en orden de secuencia.
  Stream<List<EventoTurno>> observarPorJuego(String juegoId);

  /// Eventos vigentes de todos los juegos del equipo que ya empezaron (en curso
  /// o finalizados), por juego y secuencia. Es la base de las estadísticas: los
  /// juegos programados o cancelados no aportan turnos.
  Stream<List<EventoTurno>> observarPorEquipo(String equipoId);

  /// Carreras del rival de todos los juegos del equipo que ya empezaron.
  Stream<List<CarreraRival>> observarCarrerasRivalPorEquipo(String equipoId);

  /// Solo si el juego está en curso. Asigna la secuencia.
  Future<EventoTurno> agregar(NuevoEventoTurno evento);

  /// Marca el último evento vigente como eliminado. `null` si no había.
  Future<EventoTurno?> deshacerUltimo(String juegoId);

  /// Reemplaza el último evento vigente por [evento], todo o nada: si falla,
  /// el último turno queda como estaba. Lanza `FallaRegla` si no hay turno que
  /// reemplazar.
  Future<EventoTurno> reemplazarUltimo(NuevoEventoTurno evento);

  Stream<List<CarreraRival>> observarCarrerasRival(String juegoId);

  /// Fija las carreras del rival en una entrada (crea o reemplaza).
  Future<void> establecerCarrerasRival(
    String juegoId,
    int entrada,
    int carreras,
  );
}

abstract interface class PreferenciaRepositorio {
  Future<String?> obtener(String clave);

  /// El valor de [clave] cada vez que cambia (`null` si no hay ninguno).
  Stream<String?> observar(String clave);

  Future<void> guardar(String clave, String valor);

  /// Quita [clave]. Si no existía no pasa nada.
  Future<void> eliminar(String clave);
}

/// Quién puede abrir la app en este teléfono: la cuenta, su contraseña y el
/// código de recuperación.
///
/// La interfaz existe para que, cuando haya cuentas en la nube, solo cambie la
/// implementación y no las pantallas. Hoy la única es la local
/// (`RepositorioAutenticacionLocal`): la cuenta vive en este teléfono y la
/// contraseña solo se guarda como hash lento, nunca en claro.
///
/// Los métodos lanzan una `Falla`: `FallaValidacion` si un dato no sirve (el
/// campo va en `campo`), `FallaAcceso` si la contraseña o el código son
/// incorrectos (con los intentos que quedan o la espera) y `FallaRegla` si la
/// acción no corresponde al estado (por ejemplo, crear una cuenta que ya existe).
abstract interface class AutenticacionRepositorio {
  /// Quién puede usar la app ahora, cada vez que cambia.
  Stream<EstadoAcceso> observarAcceso();

  /// Crea la cuenta (primer uso) y deja la sesión abierta. Devuelve el
  /// **código de recuperación** ya formateado: es la única vez que existe en
  /// claro, y quien lo recibe debe mostrarlo.
  Future<String> crearCuenta({
    required String usuario,
    required String contrasena,
  });

  /// Abre la sesión si [contrasena] es correcta. Cada fallo cuenta: tras varios
  /// seguidos hay que esperar (ver `PoliticaIntentos`).
  Future<void> iniciarSesion(String contrasena);

  /// Cierra la sesión: la próxima vez hace falta la contraseña. No borra ningún
  /// dato del equipo.
  Future<void> cerrarSesion();

  /// Comprueba que [contrasena] sea la correcta sin cambiar nada. Cuenta para
  /// el bloqueo por intentos como cualquier otra comprobación.
  Future<void> comprobarContrasena(String contrasena);

  /// Cambia la contraseña. Pide la actual otra vez, aunque la sesión esté
  /// abierta. El código de recuperación no cambia.
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  });

  /// Elige una contraseña nueva con el código de recuperación (para quien la
  /// olvidó), abre la sesión y devuelve un código **nuevo**: el que se usó deja
  /// de servir.
  Future<String> restablecerContrasena({
    required String codigo,
    required String nueva,
  });

  /// Genera otro código de recuperación (el anterior deja de servir). Pide la
  /// contraseña.
  Future<String> nuevoCodigoDeRecuperacion(String contrasena);

  /// Activa entrar con el PIN, patrón o huella del teléfono: pide la contraseña
  /// (y el PIN, para confirmar que funciona) y guarda la llave de la base
  /// protegida por el teléfono. Devuelve `false` si la persona canceló el
  /// PIN. Lanza `FallaNoDisponible` si el teléfono no lo permite.
  Future<bool> activarEntradaRapida(String contrasena);

  /// Apaga la entrada rápida y borra la llave guardada. La contraseña sigue
  /// sirviendo.
  Future<void> desactivarEntradaRapida();

  /// Abre la sesión con el PIN, patrón o huella del teléfono. Devuelve `false`
  /// si la persona canceló. Si la llave se perdió, apaga la entrada rápida y
  /// lanza `FallaDatos`: hay que entrar con la contraseña.
  Future<bool> entrarConDispositivo();
}
