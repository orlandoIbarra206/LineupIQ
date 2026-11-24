import 'dart:convert';

import '../domain/entidades.dart';
import '../domain/enums.dart';
import 'base_de_datos.dart';

/// Conversión entre filas de la base de datos y entidades del dominio.

int aMilisegundos(DateTime fecha) => fecha.toUtc().millisecondsSinceEpoch;

DateTime deMilisegundos(int ms) =>
    DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

Equipo equipoDeFila(EquipoFila f) => Equipo(
  id: f.id,
  nombre: f.nombre,
  tipoJuego: TipoJuego.deCodigo(f.tipoJuego),
);

Jugador jugadorDeFila(JugadorFila f) => Jugador(
  id: f.id,
  equipoId: f.equipoId,
  nombre: f.nombre,
  posicion: Posicion.deCodigo(f.posicion),
  numero: f.numero,
);

Juego juegoDeFila(JuegoFila f) => Juego(
  id: f.id,
  equipoId: f.equipoId,
  temporadaId: f.temporadaId,
  categoria: CategoriaJuego.deCodigo(f.categoria),
  tipoJuego: TipoJuego.deCodigo(f.tipoJuego),
  rival: f.rival,
  fechaHora: deMilisegundos(f.fechaHora),
  lugar: f.lugar,
  estado: EstadoJuego.deCodigo(f.estado),
  somosLocales: f.somosLocales,
  entradasProgramadas: f.entradasProgramadas,
  bateadoresEnOrden: f.bateadoresEnOrden,
  iniciadoEn: f.iniciadoEn == null ? null : deMilisegundos(f.iniciadoEn!),
  finalizadoEn: f.finalizadoEn == null ? null : deMilisegundos(f.finalizadoEn!),
);

String codificarMovimientos(List<MovimientoCorredor> movimientos) =>
    jsonEncode(<Map<String, String>>[
      for (final MovimientoCorredor m in movimientos)
        <String, String>{
          'jugador_id': m.jugadorId,
          'desde': m.desde.codigo,
          'hasta': m.hasta.codigo,
        },
    ]);

List<MovimientoCorredor> decodificarMovimientos(String texto) {
  final Object? datos = jsonDecode(texto);
  if (datos is! List) {
    throw const FormatException('movimientos no es una lista');
  }
  return <MovimientoCorredor>[
    for (final Object? item in datos) _movimientoDeJson(item),
  ];
}

MovimientoCorredor _movimientoDeJson(Object? item) {
  if (item is! Map<String, Object?>) {
    throw const FormatException('movimiento con formato inválido');
  }
  return MovimientoCorredor(
    jugadorId: item['jugador_id']! as String,
    desde: UbicacionCorredor.deCodigo(item['desde']! as String),
    hasta: UbicacionCorredor.deCodigo(item['hasta']! as String),
  );
}

EventoTurno eventoDeFila(EventoTurnoFila f) => EventoTurno(
  id: f.id,
  secuencia: f.secuencia,
  marcaTiempo: deMilisegundos(f.marcaTiempo),
  juegoId: f.juegoId,
  jugadorId: f.jugadorId,
  resultado: TipoResultado.deCodigo(f.resultado),
  entrada: f.entrada,
  mitad: Mitad.deCodigo(f.mitad),
  outsAntes: f.outsAntes,
  outsGenerados: f.outsGenerados,
  carrerasAnotadas: f.carrerasAnotadas,
  carrerasImpulsadas: f.carrerasImpulsadas,
  movimientos: decodificarMovimientos(f.movimientos),
);
