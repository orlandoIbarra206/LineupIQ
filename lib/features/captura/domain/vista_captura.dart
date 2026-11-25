import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/domain/reglas_modalidad.dart';
import '../../../core/errors/falla.dart';
import 'maquina_juego.dart';
import 'marcador.dart';
import 'situacion_juego.dart';

/// Todo lo que la pantalla de captura necesita saber de un juego, derivado de
/// los datos guardados (juego, orden al bat, eventos y carreras del rival).
/// Nada de esto se guarda: se recalcula cada vez que cambia un dato.
final class VistaCaptura {
  const VistaCaptura({
    required this.juego,
    required this.orden,
    required this.eventos,
    required this.carrerasRival,
    required this.situacion,
    required this.marcador,
  });

  final Juego juego;

  /// Ids de jugador en orden de bateo (nunca vacío).
  final List<String> orden;

  /// Eventos vigentes (sin los deshechos), por secuencia.
  final List<EventoTurno> eventos;
  final List<CarreraRival> carrerasRival;
  final SituacionJuego situacion;
  final Marcador marcador;

  /// Quién batea ahora.
  String get bateadorId => situacion.proximoBateador(orden);

  /// Lugar del bateador actual en el orden (1 es el primero).
  int get posicionEnOrden => (situacion.turnosAlBat % orden.length) + 1;

  EventoTurno? get ultimoEvento => eventos.isEmpty ? null : eventos.last;

  /// Entrada a la que se cargan las carreras del rival: la media entrada del
  /// rival más reciente que ya ocurrió.
  ///
  /// Si somos locales, el rival batea antes que nosotros en la misma entrada;
  /// si somos visitantes, batea después, así que en la primera mitad de
  /// nuestra primera entrada todavía no ha bateado (0).
  int get entradaRival =>
      juego.somosLocales ? situacion.entrada : situacion.entrada - 1;

  /// Quiénes pueden intentar robar ahora: vacío si la liga no permite robos o
  /// si ningún corredor tiene la base siguiente libre.
  List<(UbicacionCorredor base, String jugadorId)> get corredoresQueRoban =>
      ReglasModalidad.de(juego.tipoJuego).permiteRobos
      ? MaquinaJuego.corredoresQueRoban(situacion)
      : const <(UbicacionCorredor, String)>[];

  /// Entradas completas (las dos mitades jugadas) hasta ahora. Como solo se
  /// anota nuestra mitad, la entrada anterior a la actual ya terminó. Si somos
  /// visitantes, la mitad del rival de la entrada que acaba de terminar puede
  /// estar todavía en juego: el aviso de misericordia es una sugerencia que la
  /// persona confirma al terminar el juego.
  int get entradasCompletas => situacion.entrada - 1;

  /// La regla de misericordia de la liga, si el marcador ya la cumple: el juego
  /// puede terminar. Es un aviso, no obliga a nada.
  Misericordia? get misericordia =>
      ReglasModalidad.de(juego.tipoJuego).misericordiaCumplida(
        entradasCompletas: entradasCompletas,
        nosotros: marcador.nosotros,
        rival: marcador.rival,
      );

  /// Se pueden anotar carreras del rival solo si ya bateó alguna vez.
  bool get puedeAjustarRival => entradaRival >= 1;

  int get carrerasRivalEnEntrada => marcador.rivalPorEntrada[entradaRival] ?? 0;

  /// La situación justo antes del último turno (para corregirlo).
  SituacionJuego situacionAntesDelUltimo() => MaquinaJuego.derivar(
    eventos.take(eventos.isEmpty ? 0 : eventos.length - 1),
  );
}

/// Arma la vista. Lanza [FallaRegla] si el juego no tiene orden al bat o si
/// los eventos guardados no encajan entre sí (datos dañados): la pantalla lo
/// muestra como error en vez de ocultarlo.
VistaCaptura construirVista({
  required Juego juego,
  required List<String> orden,
  required List<EventoTurno> eventos,
  required List<CarreraRival> carrerasRival,
}) {
  if (orden.isEmpty) {
    throw const FallaRegla('El juego no tiene orden al bat');
  }
  final List<EventoTurno> vigentes = <EventoTurno>[
    ...eventos,
  ]..sort((EventoTurno a, EventoTurno b) => a.secuencia.compareTo(b.secuencia));
  return VistaCaptura(
    juego: juego,
    orden: List<String>.unmodifiable(orden),
    eventos: List<EventoTurno>.unmodifiable(vigentes),
    carrerasRival: List<CarreraRival>.unmodifiable(carrerasRival),
    situacion: MaquinaJuego.derivar(vigentes),
    marcador: Marcador.de(vigentes, carrerasRival),
  );
}
