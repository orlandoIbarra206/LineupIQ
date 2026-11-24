import 'package:drift/drift.dart';

import '../domain/entidades.dart';
import '../domain/enums.dart';
import '../domain/repositorios.dart';
import '../errors/falla.dart';
import 'base_de_datos.dart';
import 'convertidores.dart';

class RepositorioEventoDrift implements EventoRepositorio {
  RepositorioEventoDrift(this._db, this._nuevoId, this._ahora);

  final BaseDeDatos _db;
  final IdGenerador _nuevoId;
  final Reloj _ahora;

  Future<void> _exigirEnCurso(String juegoId) async {
    final JuegoFila? juego =
        await (_db.select(_db.juegos)..where(
              ($JuegosTable t) => t.id.equals(juegoId) & t.eliminadoEn.isNull(),
            ))
            .getSingleOrNull();
    if (juego == null) throw FallaNoEncontrado('Juego $juegoId no existe');
    if (EstadoJuego.deCodigo(juego.estado) != EstadoJuego.enCurso) {
      throw const FallaRegla('El juego no está en curso');
    }
  }

  @override
  Stream<List<EventoTurno>> observarPorJuego(String juegoId) {
    final SimpleSelectStatement<$EventosTurnoTable, EventoTurnoFila> consulta =
        _db.select(_db.eventosTurno)
          ..where(
            ($EventosTurnoTable t) =>
                t.juegoId.equals(juegoId) & t.eliminadoEn.isNull(),
          )
          ..orderBy([($EventosTurnoTable t) => OrderingTerm.asc(t.secuencia)]);
    return consulta.watch().map(
      (List<EventoTurnoFila> filas) => filas.map(eventoDeFila).toList(),
    );
  }

  /// Códigos de los estados de un juego que ya empezó.
  static final List<String> _estadosIniciados = <String>[
    EstadoJuego.enCurso.codigo,
    EstadoJuego.finalizado.codigo,
  ];

  @override
  Stream<List<EventoTurno>> observarPorEquipo(String equipoId) {
    final JoinedSelectStatement<HasResultSet, dynamic> consulta =
        _db.select(_db.eventosTurno).join(<Join<HasResultSet, dynamic>>[
            innerJoin(
              _db.juegos,
              _db.juegos.id.equalsExp(_db.eventosTurno.juegoId),
            ),
          ])
          ..where(
            _db.juegos.equipoId.equals(equipoId) &
                _db.juegos.eliminadoEn.isNull() &
                _db.juegos.estado.isIn(_estadosIniciados) &
                _db.eventosTurno.eliminadoEn.isNull(),
          )
          ..orderBy(<OrderingTerm>[
            OrderingTerm.asc(_db.eventosTurno.juegoId),
            OrderingTerm.asc(_db.eventosTurno.secuencia),
          ]);
    return consulta.watch().map(
      (List<TypedResult> filas) => <EventoTurno>[
        for (final TypedResult f in filas)
          eventoDeFila(f.readTable(_db.eventosTurno)),
      ],
    );
  }

  @override
  Stream<List<CarreraRival>> observarCarrerasRivalPorEquipo(String equipoId) {
    final JoinedSelectStatement<HasResultSet, dynamic> consulta =
        _db.select(_db.carrerasRival).join(<Join<HasResultSet, dynamic>>[
          innerJoin(
            _db.juegos,
            _db.juegos.id.equalsExp(_db.carrerasRival.juegoId),
          ),
        ])..where(
          _db.juegos.equipoId.equals(equipoId) &
              _db.juegos.eliminadoEn.isNull() &
              _db.juegos.estado.isIn(_estadosIniciados) &
              _db.carrerasRival.eliminadoEn.isNull(),
        );
    return consulta.watch().map(
      (List<TypedResult> filas) => <CarreraRival>[
        for (final TypedResult f in filas)
          CarreraRival(
            juegoId: f.readTable(_db.carrerasRival).juegoId,
            entrada: f.readTable(_db.carrerasRival).entrada,
            carreras: f.readTable(_db.carrerasRival).carreras,
          ),
      ],
    );
  }

  @override
  Future<EventoTurno> agregar(NuevoEventoTurno e) async {
    if (e.entrada < 1) {
      throw const FallaValidacion('entrada', 'La entrada empieza en 1');
    }
    if (e.outsAntes < 0 || e.outsAntes > 2) {
      throw const FallaValidacion('outs', 'Outs antes de la jugada: 0 a 2');
    }
    if (e.outsGenerados < 0 || e.outsAntes + e.outsGenerados > 3) {
      throw const FallaValidacion('outs', 'La jugada pasa de 3 outs');
    }
    if (e.carrerasAnotadas < 0 || e.carrerasImpulsadas < 0) {
      throw const FallaValidacion(
        'carreras',
        'Las carreras no pueden ser negativas',
      );
    }
    return _db.transaction(() async {
      await _exigirEnCurso(e.juegoId);
      // La secuencia cuenta también los eventos deshechos: no se reutiliza.
      final QueryRow maximo = await _db
          .customSelect(
            'SELECT COALESCE(MAX(secuencia), 0) AS m FROM evento_turno '
            'WHERE juego_id = ?',
            variables: <Variable<Object>>[Variable<String>(e.juegoId)],
          )
          .getSingle();
      final int secuencia = maximo.read<int>('m') + 1;
      final int ahora = aMilisegundos(_ahora());
      final String id = _nuevoId();
      await _db
          .into(_db.eventosTurno)
          .insert(
            EventosTurnoCompanion.insert(
              id: id,
              creadoEn: ahora,
              actualizadoEn: ahora,
              juegoId: e.juegoId,
              secuencia: secuencia,
              jugadorId: e.jugadorId,
              resultado: e.resultado.codigo,
              entrada: e.entrada,
              mitad: e.mitad.codigo,
              outsAntes: e.outsAntes,
              outsGenerados: e.outsGenerados,
              carrerasAnotadas: e.carrerasAnotadas,
              carrerasImpulsadas: e.carrerasImpulsadas,
              movimientos: codificarMovimientos(e.movimientos),
              marcaTiempo: ahora,
            ),
          );
      return EventoTurno(
        id: id,
        secuencia: secuencia,
        marcaTiempo: deMilisegundos(ahora),
        juegoId: e.juegoId,
        jugadorId: e.jugadorId,
        resultado: e.resultado,
        entrada: e.entrada,
        mitad: e.mitad,
        outsAntes: e.outsAntes,
        outsGenerados: e.outsGenerados,
        carrerasAnotadas: e.carrerasAnotadas,
        carrerasImpulsadas: e.carrerasImpulsadas,
        movimientos: e.movimientos,
      );
    });
  }

  @override
  Future<EventoTurno?> deshacerUltimo(String juegoId) {
    return _db.transaction(() async {
      await _exigirEnCurso(juegoId);
      final EventoTurnoFila? ultimo =
          await (_db.select(_db.eventosTurno)
                ..where(
                  ($EventosTurnoTable t) =>
                      t.juegoId.equals(juegoId) & t.eliminadoEn.isNull(),
                )
                ..orderBy([
                  ($EventosTurnoTable t) => OrderingTerm.desc(t.secuencia),
                ])
                ..limit(1))
              .getSingleOrNull();
      if (ultimo == null) return null;
      final int ahora = aMilisegundos(_ahora());
      await (_db.update(
        _db.eventosTurno,
      )..where(($EventosTurnoTable t) => t.id.equals(ultimo.id))).write(
        EventosTurnoCompanion(
          eliminadoEn: Value(ahora),
          actualizadoEn: Value(ahora),
        ),
      );
      return eventoDeFila(ultimo);
    });
  }

  @override
  Future<EventoTurno> reemplazarUltimo(NuevoEventoTurno evento) {
    return _db.transaction(() async {
      final EventoTurno? anterior = await deshacerUltimo(evento.juegoId);
      if (anterior == null) {
        throw const FallaRegla('No hay un turno que corregir');
      }
      return agregar(evento);
    });
  }

  @override
  Stream<List<CarreraRival>> observarCarrerasRival(String juegoId) {
    final SimpleSelectStatement<$CarrerasRivalTable, CarreraRivalFila>
    consulta = _db.select(_db.carrerasRival)
      ..where(
        ($CarrerasRivalTable t) =>
            t.juegoId.equals(juegoId) & t.eliminadoEn.isNull(),
      )
      ..orderBy([($CarrerasRivalTable t) => OrderingTerm.asc(t.entrada)]);
    return consulta.watch().map(
      (List<CarreraRivalFila> filas) => <CarreraRival>[
        for (final CarreraRivalFila f in filas)
          CarreraRival(
            juegoId: f.juegoId,
            entrada: f.entrada,
            carreras: f.carreras,
          ),
      ],
    );
  }

  @override
  Future<void> establecerCarrerasRival(
    String juegoId,
    int entrada,
    int carreras,
  ) async {
    if (entrada < 1) {
      throw const FallaValidacion('entrada', 'La entrada empieza en 1');
    }
    if (carreras < 0 || carreras > 99) {
      throw const FallaValidacion('carreras', 'Carreras fuera de 0 a 99');
    }
    await _db.transaction(() async {
      await _exigirEnCurso(juegoId);
      final int ahora = aMilisegundos(_ahora());
      await _db
          .into(_db.carrerasRival)
          .insert(
            CarrerasRivalCompanion.insert(
              id: _nuevoId(),
              creadoEn: ahora,
              actualizadoEn: ahora,
              juegoId: juegoId,
              entrada: entrada,
              carreras: carreras,
            ),
            onConflict: DoUpdate(
              (_) => CarrerasRivalCompanion(
                carreras: Value(carreras),
                actualizadoEn: Value(ahora),
                eliminadoEn: const Value(null),
              ),
              target: <Column<Object>>[
                _db.carrerasRival.juegoId,
                _db.carrerasRival.entrada,
              ],
            ),
          );
    });
  }
}
