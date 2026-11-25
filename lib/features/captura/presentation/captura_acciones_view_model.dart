import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/domain/repositorios.dart';
import '../../../core/errors/falla.dart';
import '../domain/jugada.dart';
import '../domain/maquina_juego.dart';
import '../domain/situacion_juego.dart';
import '../domain/vista_captura.dart';

/// Qué falló en la última acción.
enum ErrorCaptura {
  /// Falla genérica: se pide reintentar.
  general,

  /// La corrección de corredores no es posible según las reglas.
  correccionInvalida,

  /// No se pudo terminar el juego.
  terminar,

  /// No se pudo iniciar el juego.
  iniciar,
}

/// Estado de las acciones de la captura en vivo.
sealed class CapturaAccionEstado {
  const CapturaAccionEstado();
}

final class CapturaInactiva extends CapturaAccionEstado {
  const CapturaInactiva();
}

final class CapturaEnProceso extends CapturaAccionEstado {
  const CapturaEnProceso();
}

final class CapturaConError extends CapturaAccionEstado {
  const CapturaConError(this.tipo);

  final ErrorCaptura tipo;
}

/// El último turno no se pudo guardar. Se conserva en memoria para
/// reintentarlo: un turno anotado nunca se pierde por una falla al guardar.
final class CapturaTurnoPendiente extends CapturaAccionEstado {
  const CapturaTurnoPendiente(this.evento);

  final NuevoEventoTurno evento;
}

/// Resultado de intentar iniciar un juego.
enum ResultadoIniciar { ok, sinOrden, error }

/// Acciones de la captura en vivo: iniciar, anotar un turno, deshacer, corregir
/// corredores, ajustar las carreras del rival y terminar.
///
/// Cada acción lee los datos **frescos de la base** (no de la pantalla), así
/// que dos toques seguidos nunca trabajan con una situación atrasada. El
/// guardado es inmediato, sin botón de guardar.
class CapturaAcciones extends Notifier<CapturaAccionEstado> {
  @override
  CapturaAccionEstado build() => const CapturaInactiva();

  /// Los repositorios se toman **antes** de la primera espera de cada acción:
  /// si nadie escucha este notificador (por ejemplo, al iniciar desde la
  /// lista) o la pantalla se cierra a medias, `ref` ya no se puede usar, pero
  /// la acción en curso sí puede terminar de guardar.
  (JuegoRepositorio, EventoRepositorio) _repos() =>
      (ref.read(juegoRepositorioProvider), ref.read(eventoRepositorioProvider));

  /// Arma la vista con lo que hay guardado ahora mismo.
  Future<VistaCaptura> _vistaFresca(
    String juegoId,
    JuegoRepositorio juegos,
    EventoRepositorio repoEventos,
  ) async {
    final Juego juego = await juegos.obtener(juegoId);
    final Alineacion? alineacion = await juegos.obtenerAlineacion(juegoId);
    final List<EventoTurno> eventos = await repoEventos
        .observarPorJuego(juegoId)
        .first;
    final List<CarreraRival> rival = await repoEventos
        .observarCarrerasRival(juegoId)
        .first;
    return construirVista(
      juego: juego,
      orden: alineacion?.jugadorIds ?? const <String>[],
      eventos: eventos,
      carrerasRival: rival,
    );
  }

  /// Quita un error mostrado, por ejemplo al abrir de nuevo la hoja de
  /// corrección.
  void limpiarError() {
    if (state is CapturaConError) state = const CapturaInactiva();
  }

  bool get _ocupado =>
      state is CapturaEnProceso || state is CapturaTurnoPendiente;

  /// Pasa un juego programado a "En curso". Requiere un orden al bat.
  Future<ResultadoIniciar> iniciar(String juegoId) async {
    if (state is CapturaEnProceso) return ResultadoIniciar.error;
    state = const CapturaEnProceso();
    final (JuegoRepositorio juegos, _) = _repos();
    try {
      final Alineacion? orden = await juegos.obtenerAlineacion(juegoId);
      if (orden == null || orden.jugadorIds.isEmpty) {
        if (ref.mounted) state = const CapturaInactiva();
        return ResultadoIniciar.sinOrden;
      }
      final Juego juego = await juegos.obtener(juegoId);
      if (juego.estado != EstadoJuego.enCurso) {
        await juegos.cambiarEstado(juegoId, EstadoJuego.enCurso);
      }
      if (ref.mounted) state = const CapturaInactiva();
      return ResultadoIniciar.ok;
    } on Object {
      if (ref.mounted) state = const CapturaConError(ErrorCaptura.iniciar);
      return ResultadoIniciar.error;
    }
  }

  /// Anota el turno del bateador actual con [resultado], con las reglas
  /// estándar de avance de corredores.
  Future<void> registrar(String juegoId, TipoResultado resultado) async {
    if (_ocupado) return;
    state = const CapturaEnProceso();
    final (JuegoRepositorio juegos, EventoRepositorio eventos) = _repos();
    try {
      final VistaCaptura vista = await _vistaFresca(juegoId, juegos, eventos);
      final Jugada jugada = MaquinaJuego.resolver(
        vista.situacion,
        resultado,
        vista.bateadorId,
      );
      final NuevoEventoTurno evento = MaquinaJuego.construirEvento(
        juegoId: juegoId,
        mitad: vista.juego.nuestraMitad,
        situacion: vista.situacion,
        jugada: jugada,
      );
      await _guardarTurno(evento, eventos);
    } on Object {
      if (ref.mounted) state = const CapturaConError(ErrorCaptura.general);
    }
  }

  /// Anota un robo de base de [corredorId]: llega a la base siguiente si
  /// [exito], o es out si no. No es un turno al bat: el bateador sigue siendo
  /// el mismo.
  Future<void> registrarRobo(
    String juegoId,
    String corredorId, {
    required bool exito,
  }) async {
    if (_ocupado) return;
    state = const CapturaEnProceso();
    final (JuegoRepositorio juegos, EventoRepositorio eventos) = _repos();
    try {
      final VistaCaptura vista = await _vistaFresca(juegoId, juegos, eventos);
      final Jugada jugada = MaquinaJuego.resolverRobo(
        vista.situacion,
        exito ? TipoResultado.roboDeBase : TipoResultado.atrapadoRobando,
        corredorId,
      );
      await _guardarTurno(
        MaquinaJuego.construirEvento(
          juegoId: juegoId,
          mitad: vista.juego.nuestraMitad,
          situacion: vista.situacion,
          jugada: jugada,
        ),
        eventos,
      );
    } on Object {
      if (ref.mounted) state = const CapturaConError(ErrorCaptura.general);
    }
  }

  /// Guarda el turno; si el almacenamiento falla lo conserva para reintentar.
  Future<void> _guardarTurno(
    NuevoEventoTurno evento,
    EventoRepositorio eventos,
  ) async {
    try {
      await eventos.agregar(evento);
      if (ref.mounted) state = const CapturaInactiva();
    } on FallaRegla {
      if (ref.mounted) state = const CapturaConError(ErrorCaptura.general);
    } on FallaValidacion {
      if (ref.mounted) state = const CapturaConError(ErrorCaptura.general);
    } on FallaNoEncontrado {
      if (ref.mounted) state = const CapturaConError(ErrorCaptura.general);
    } on Object {
      // Falla del almacenamiento: el turno queda pendiente, no se pierde.
      if (ref.mounted) state = CapturaTurnoPendiente(evento);
    }
  }

  /// Reintenta guardar el turno que quedó pendiente.
  Future<void> reintentarPendiente() async {
    final CapturaAccionEstado actual = state;
    if (actual is! CapturaTurnoPendiente) return;
    state = const CapturaEnProceso();
    await _guardarTurno(actual.evento, ref.read(eventoRepositorioProvider));
  }

  /// Deshace el último turno.
  Future<void> deshacer(String juegoId) async {
    if (_ocupado) return;
    state = const CapturaEnProceso();
    final (_, EventoRepositorio eventos) = _repos();
    try {
      await eventos.deshacerUltimo(juegoId);
      if (ref.mounted) state = const CapturaInactiva();
    } on Object {
      if (ref.mounted) state = const CapturaConError(ErrorCaptura.general);
    }
  }

  /// Reemplaza el último turno corrigiendo el destino de los corredores
  /// ([destinos]: id del corredor → dónde terminó). Los corredores que no
  /// aparezcan siguen con su destino estándar. Devuelve `true` si se aplicó.
  Future<bool> corregirUltimo(
    String juegoId,
    Map<String, UbicacionCorredor> destinos,
  ) async {
    if (_ocupado) return false;
    state = const CapturaEnProceso();
    final (JuegoRepositorio juegos, EventoRepositorio eventos) = _repos();
    try {
      final VistaCaptura vista = await _vistaFresca(juegoId, juegos, eventos);
      final EventoTurno? ultimo = vista.ultimoEvento;
      // Un robo no tiene corredores que corregir: se deshace y se vuelve a
      // anotar.
      if (ultimo == null || ultimo.resultado.esRobo) {
        if (ref.mounted) state = const CapturaInactiva();
        return false;
      }
      final SituacionJuego antes = vista.situacionAntesDelUltimo();
      final List<MovimientoCorredor> porDefecto =
          MaquinaJuego.movimientosPorDefecto(
            antes,
            ultimo.resultado,
            ultimo.jugadorId,
          );
      final List<MovimientoCorredor> corregidos = <MovimientoCorredor>[
        for (final MovimientoCorredor m in porDefecto)
          if (m.desde == UbicacionCorredor.bateo)
            m
          else
            MovimientoCorredor(
              jugadorId: m.jugadorId,
              desde: m.desde,
              hasta: destinos[m.jugadorId] ?? m.hasta,
            ),
      ];
      final Jugada jugada = MaquinaJuego.resolver(
        antes,
        ultimo.resultado,
        ultimo.jugadorId,
        correccion: corregidos,
      );
      await eventos.reemplazarUltimo(
        MaquinaJuego.construirEvento(
          juegoId: juegoId,
          mitad: vista.juego.nuestraMitad,
          situacion: antes,
          jugada: jugada,
        ),
      );
      if (ref.mounted) state = const CapturaInactiva();
      return true;
    } on FallaRegla {
      if (ref.mounted) {
        state = const CapturaConError(ErrorCaptura.correccionInvalida);
      }
      return false;
    } on Object {
      if (ref.mounted) state = const CapturaConError(ErrorCaptura.general);
      return false;
    }
  }

  /// Suma o resta ([delta]) carreras del rival en la entrada que corresponde.
  Future<void> ajustarRival(String juegoId, int delta) async {
    if (_ocupado) return;
    state = const CapturaEnProceso();
    final (JuegoRepositorio juegos, EventoRepositorio eventos) = _repos();
    try {
      final VistaCaptura vista = await _vistaFresca(juegoId, juegos, eventos);
      if (vista.puedeAjustarRival) {
        final int nuevo = (vista.carrerasRivalEnEntrada + delta).clamp(0, 99);
        if (nuevo != vista.carrerasRivalEnEntrada) {
          await eventos.establecerCarrerasRival(
            juegoId,
            vista.entradaRival,
            nuevo,
          );
        }
      }
      if (ref.mounted) state = const CapturaInactiva();
    } on Object {
      if (ref.mounted) state = const CapturaConError(ErrorCaptura.general);
    }
  }

  /// Termina el juego (pasa a "Finalizado"). Devuelve `true` si se terminó.
  Future<bool> terminar(String juegoId) async {
    if (_ocupado) return false;
    state = const CapturaEnProceso();
    final (JuegoRepositorio juegos, _) = _repos();
    try {
      await juegos.cambiarEstado(juegoId, EstadoJuego.finalizado);
      if (ref.mounted) state = const CapturaInactiva();
      return true;
    } on Object {
      if (ref.mounted) state = const CapturaConError(ErrorCaptura.terminar);
      return false;
    }
  }
}

final capturaAccionesProvider =
    NotifierProvider.autoDispose<CapturaAcciones, CapturaAccionEstado>(
      CapturaAcciones.new,
    );
