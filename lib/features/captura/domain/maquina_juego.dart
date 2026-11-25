import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/errors/falla.dart';
import 'jugada.dart';
import 'situacion_juego.dart';

/// Reglas del juego como funciones puras (sin Flutter, sin base de datos).
///
/// Flujo de una captura:
/// 1. [resolver] convierte "bateador + resultado" en una [Jugada], con las
///    reglas estándar o con una corrección manual de los corredores.
/// 2. [construirEvento] arma el evento que se guarda.
/// 3. La situación **nunca se guarda**: se recalcula con [derivar] a partir de
///    los eventos vigentes. Por eso deshacer es quitar el último evento y
///    volver a derivar; no existe un estado que pueda quedar inconsistente.
///
/// Las reglas estándar son las del prototipo (documento maestro, 6.3). Las
/// correcciones manuales se aceptan siempre que respeten lo básico del
/// béisbol: nadie retrocede, nadie rebasa a otro corredor, dos corredores no
/// comparten base y no hay más de tres outs.
abstract final class MaquinaJuego {
  // ---------------------------------------------------------------------
  // Resolver una jugada
  // ---------------------------------------------------------------------

  /// Resuelve el turno del [bateadorId] con [resultado].
  ///
  /// Sin [correccion] se aplican las reglas estándar. Con ella, [correccion]
  /// reemplaza los movimientos de los **corredores** (el destino del bateador
  /// lo fija el resultado y no se puede cambiar).
  ///
  /// Lanza [FallaRegla] si la corrección es imposible.
  static Jugada resolver(
    SituacionJuego situacion,
    TipoResultado resultado,
    String bateadorId, {
    List<MovimientoCorredor>? correccion,
  }) {
    final List<MovimientoCorredor> estandar = _movimientosEstandar(
      situacion.bases,
      resultado,
      bateadorId,
    );
    final List<MovimientoCorredor> movimientos = correccion ?? estandar;
    _validarMovimientos(situacion, bateadorId, movimientos);

    if (correccion != null) {
      final UbicacionCorredor destinoEstandar = estandar.last.hasta;
      final UbicacionCorredor destinoCorregido = movimientos
          .singleWhere(
            (MovimientoCorredor m) => m.desde == UbicacionCorredor.bateo,
          )
          .hasta;
      if (destinoCorregido != destinoEstandar) {
        throw const FallaRegla(
          'La corrección no puede cambiar el destino del bateador',
        );
      }
    }
    return _construirJugada(situacion, resultado, bateadorId, movimientos);
  }

  /// Movimientos de las reglas estándar para [resultado] en esta [situacion]
  /// (los que se aplican si no hay corrección): corredores de la base más
  /// adelantada a la más atrasada, y al final el bateador. Sirve de punto de
  /// partida para corregir a mano.
  static List<MovimientoCorredor> movimientosPorDefecto(
    SituacionJuego situacion,
    TipoResultado resultado,
    String bateadorId,
  ) => _movimientosEstandar(situacion.bases, resultado, bateadorId);

  /// Movimientos de las reglas estándar: corredores de la base más adelantada
  /// a la más atrasada, y al final el bateador.
  static List<MovimientoCorredor> _movimientosEstandar(
    Bases bases,
    TipoResultado resultado,
    String bateadorId,
  ) {
    final List<(UbicacionCorredor, String)> corredores = bases.ocupadas;

    List<MovimientoCorredor> avanzan(int cuantas) => <MovimientoCorredor>[
      for (final (UbicacionCorredor base, String id) in corredores)
        MovimientoCorredor(
          jugadorId: id,
          desde: base,
          hasta: _avanzar(base, cuantas),
        ),
    ];

    List<MovimientoCorredor> seQuedan() => <MovimientoCorredor>[
      for (final (UbicacionCorredor base, String id) in corredores)
        MovimientoCorredor(jugadorId: id, desde: base, hasta: base),
    ];

    // Base por bolas: solo avanzan los corredores forzados, es decir, los que
    // forman una cadena continua desde primera.
    List<MovimientoCorredor> avanzanForzados() {
      final bool forzadaSegunda = bases.primera != null;
      final bool forzadaTercera = forzadaSegunda && bases.segunda != null;
      final bool forzadaHome = forzadaTercera && bases.tercera != null;
      return <MovimientoCorredor>[
        for (final (UbicacionCorredor base, String id) in corredores)
          MovimientoCorredor(
            jugadorId: id,
            desde: base,
            hasta: switch (base) {
              UbicacionCorredor.tercera =>
                forzadaHome ? UbicacionCorredor.home : base,
              UbicacionCorredor.segunda =>
                forzadaTercera ? UbicacionCorredor.tercera : base,
              UbicacionCorredor.primera => UbicacionCorredor.segunda,
              _ => base,
            },
          ),
      ];
    }

    // Elevado de sacrificio: anota el corredor de tercera; los demás se quedan.
    List<MovimientoCorredor> anotaElDeTercera() => <MovimientoCorredor>[
      for (final (UbicacionCorredor base, String id) in corredores)
        MovimientoCorredor(
          jugadorId: id,
          desde: base,
          hasta: base == UbicacionCorredor.tercera
              ? UbicacionCorredor.home
              : base,
        ),
    ];

    // Jugada de selección: la defensa saca al corredor más adelantado; los
    // demás avanzan solo si el bateador los fuerza (como en una base por
    // bolas). Si la defensa eligió otra cosa, se corrige a mano.
    List<MovimientoCorredor> sacanAlMasAdelantado() {
      final List<MovimientoCorredor> forzados = avanzanForzados();
      return <MovimientoCorredor>[
        for (int i = 0; i < forzados.length; i++)
          i == 0
              ? MovimientoCorredor(
                  jugadorId: forzados[i].jugadorId,
                  desde: forzados[i].desde,
                  hasta: UbicacionCorredor.out,
                )
              : forzados[i],
      ];
    }

    MovimientoCorredor bateador(UbicacionCorredor hasta) => MovimientoCorredor(
      jugadorId: bateadorId,
      desde: UbicacionCorredor.bateo,
      hasta: hasta,
    );

    return switch (resultado) {
      TipoResultado.sencillo || TipoResultado.error => <MovimientoCorredor>[
        ...avanzan(1),
        bateador(UbicacionCorredor.primera),
      ],
      TipoResultado.doble => <MovimientoCorredor>[
        ...avanzan(2),
        bateador(UbicacionCorredor.segunda),
      ],
      TipoResultado.triple => <MovimientoCorredor>[
        ...avanzan(3),
        bateador(UbicacionCorredor.tercera),
      ],
      TipoResultado.homerun => <MovimientoCorredor>[
        ...avanzan(4),
        bateador(UbicacionCorredor.home),
      ],
      TipoResultado.basePorBolas ||
      TipoResultado.bateadorGolpeado => <MovimientoCorredor>[
        ...avanzanForzados(),
        bateador(UbicacionCorredor.primera),
      ],
      TipoResultado.ponche || TipoResultado.out => <MovimientoCorredor>[
        ...seQuedan(),
        bateador(UbicacionCorredor.out),
      ],
      TipoResultado.elevadoSacrificio => <MovimientoCorredor>[
        ...anotaElDeTercera(),
        bateador(UbicacionCorredor.out),
      ],
      TipoResultado.jugadaSeleccion => <MovimientoCorredor>[
        ...sacanAlMasAdelantado(),
        bateador(UbicacionCorredor.primera),
      ],
      // Un robo no es un turno al bat: se resuelve con [resolverRobo].
      TipoResultado.roboDeBase || TipoResultado.atrapadoRobando =>
        throw ArgumentError('Un robo de base no es un turno al bat'),
    };
  }

  /// Si [resultado] se puede anotar en esta [situacion]. Sirve para deshabilitar
  /// el botón en la captura; [resolver] lo exige igual con una [FallaRegla].
  ///
  /// - **Elevado de sacrificio**: con menos de dos outs y un corredor en
  ///   tercera (es el que anota). Con dos outs no existe: sería el tercer out.
  /// - **Jugada de selección**: con al menos un corredor en base; sin
  ///   corredores no hay a quién elegir.
  /// - Los demás resultados siempre se pueden anotar.
  static bool puedeRegistrar(
    SituacionJuego situacion,
    TipoResultado resultado,
  ) => switch (resultado) {
    TipoResultado.elevadoSacrificio =>
      situacion.outs < 2 && situacion.bases.tercera != null,
    TipoResultado.jugadaSeleccion => !situacion.bases.estaVacia,
    _ => true,
  };

  // ---------------------------------------------------------------------
  // Robos de base
  // ---------------------------------------------------------------------

  /// A dónde llega un corredor que roba desde [desde], o `null` si no puede
  /// intentarlo: la base siguiente tiene que estar libre (con dos corredores se
  /// anota primero el robo del que va adelante). Desde tercera se roba home.
  static UbicacionCorredor? destinoDeRobo(
    Bases bases,
    UbicacionCorredor desde,
  ) => switch (desde) {
    UbicacionCorredor.primera =>
      bases.segunda == null ? UbicacionCorredor.segunda : null,
    UbicacionCorredor.segunda =>
      bases.tercera == null ? UbicacionCorredor.tercera : null,
    UbicacionCorredor.tercera => UbicacionCorredor.home,
    _ => null,
  };

  /// Los corredores que pueden intentar robar ahora, de la base más adelantada
  /// a la más atrasada.
  static List<(UbicacionCorredor base, String jugadorId)> corredoresQueRoban(
    SituacionJuego situacion,
  ) => <(UbicacionCorredor, String)>[
    for (final (UbicacionCorredor base, String id) in situacion.bases.ocupadas)
      if (destinoDeRobo(situacion.bases, base) != null) (base, id),
  ];

  /// Resuelve un robo de [corredorId]: llega a la base siguiente
  /// ([TipoResultado.roboDeBase]) o es out ([TipoResultado.atrapadoRobando]).
  /// Los demás corredores se quedan donde están.
  ///
  /// Lanza [FallaRegla] si el corredor no está en base o la base siguiente está
  /// ocupada.
  static Jugada resolverRobo(
    SituacionJuego situacion,
    TipoResultado resultado,
    String corredorId,
  ) {
    if (!resultado.esRobo) {
      throw ArgumentError('$resultado no es un robo de base');
    }
    UbicacionCorredor? desde;
    for (final (UbicacionCorredor base, String id)
        in situacion.bases.ocupadas) {
      if (id == corredorId) desde = base;
    }
    if (desde == null) throw const FallaRegla('El corredor no está en base');
    final UbicacionCorredor? destino = destinoDeRobo(situacion.bases, desde);
    if (destino == null) {
      throw const FallaRegla('La base siguiente está ocupada');
    }
    return _construirRobo(
      situacion,
      resultado,
      corredorId,
      <MovimientoCorredor>[
        MovimientoCorredor(
          jugadorId: corredorId,
          desde: desde,
          hasta: resultado == TipoResultado.roboDeBase
              ? destino
              : UbicacionCorredor.out,
        ),
      ],
    );
  }

  /// Comprueba que [movimientos] sean los de un robo posible y arma la jugada.
  /// Sirve también al releer eventos guardados.
  static Jugada _construirRobo(
    SituacionJuego situacion,
    TipoResultado resultado,
    String corredorId,
    List<MovimientoCorredor> movimientos,
  ) {
    if (movimientos.length != 1 || movimientos.single.jugadorId != corredorId) {
      throw const FallaRegla(
        'Un robo tiene exactamente el movimiento del corredor',
      );
    }
    final MovimientoCorredor m = movimientos.single;
    final bool estaAhi = situacion.bases.ocupadas.any(
      ((UbicacionCorredor, String) c) => c.$1 == m.desde && c.$2 == corredorId,
    );
    if (!estaAhi) throw const FallaRegla('El corredor no estaba en esa base');
    final UbicacionCorredor? destino = destinoDeRobo(situacion.bases, m.desde);
    if (destino == null) {
      throw const FallaRegla('La base siguiente está ocupada');
    }
    final UbicacionCorredor esperado = resultado == TipoResultado.roboDeBase
        ? destino
        : UbicacionCorredor.out;
    if (m.hasta != esperado) {
      throw const FallaRegla('El destino no corresponde al robo');
    }
    final int outs = m.hasta == UbicacionCorredor.out ? 1 : 0;
    if (situacion.outs + outs > 3) {
      throw const FallaRegla('La jugada pasa de tres outs en la mitad');
    }
    return Jugada(
      resultado: resultado,
      bateadorId: corredorId,
      movimientos: List<MovimientoCorredor>.unmodifiable(movimientos),
      outsGenerados: outs,
      carrerasAnotadas: m.hasta == UbicacionCorredor.home ? 1 : 0,
      carrerasImpulsadas: 0,
    );
  }

  /// Lugar en el recorrido: 0 cajón de bateo, 1 a 3 bases, 4 home.
  static int _rango(UbicacionCorredor u) => switch (u) {
    UbicacionCorredor.bateo => 0,
    UbicacionCorredor.primera => 1,
    UbicacionCorredor.segunda => 2,
    UbicacionCorredor.tercera => 3,
    UbicacionCorredor.home => 4,
    // Inalcanzable: quien sale no se ordena (siempre se filtra antes).
    // coverage:ignore-start
    UbicacionCorredor.out => throw ArgumentError('out no tiene rango'),
    // coverage:ignore-end
  };

  static UbicacionCorredor _avanzar(UbicacionCorredor desde, int bases) {
    final int destino = _rango(desde) + bases;
    // Un corredor ya está en base (rango ≥ 1) y avanza al menos una: destino ≥ 2.
    return switch (destino) {
      2 => UbicacionCorredor.segunda,
      3 => UbicacionCorredor.tercera,
      _ => UbicacionCorredor.home,
    };
  }

  static bool _enBase(UbicacionCorredor u) =>
      u == UbicacionCorredor.primera ||
      u == UbicacionCorredor.segunda ||
      u == UbicacionCorredor.tercera;

  // ---------------------------------------------------------------------
  // Validación
  // ---------------------------------------------------------------------

  /// Comprueba que [movimientos] describan de forma posible lo que pasa con el
  /// bateador y con los corredores que hay en base. Sirve tanto para
  /// correcciones manuales como para eventos guardados.
  static void _validarMovimientos(
    SituacionJuego situacion,
    String bateadorId,
    List<MovimientoCorredor> movimientos,
  ) {
    final List<MovimientoCorredor> delBateador = movimientos
        .where((MovimientoCorredor m) => m.desde == UbicacionCorredor.bateo)
        .toList();
    if (delBateador.length != 1 || delBateador.single.jugadorId != bateadorId) {
      throw const FallaRegla(
        'Debe haber exactamente un movimiento del bateador',
      );
    }

    final List<MovimientoCorredor> delosCorredores = movimientos
        .where((MovimientoCorredor m) => m.desde != UbicacionCorredor.bateo)
        .toList();
    final List<(UbicacionCorredor, String)> esperados =
        situacion.bases.ocupadas;
    if (delosCorredores.length != esperados.length) {
      throw const FallaRegla(
        'Cada corredor en base necesita exactamente un movimiento',
      );
    }
    for (final (UbicacionCorredor base, String id) in esperados) {
      final int coincidencias = delosCorredores
          .where((MovimientoCorredor m) => m.desde == base && m.jugadorId == id)
          .length;
      if (coincidencias != 1) {
        throw FallaRegla('Falta el movimiento del corredor de ${base.codigo}');
      }
    }

    for (final MovimientoCorredor m in movimientos) {
      if (m.hasta == UbicacionCorredor.bateo) {
        throw const FallaRegla('Nadie vuelve al cajón de bateo');
      }
      if (m.hasta != UbicacionCorredor.out &&
          _rango(m.hasta) < _rango(m.desde)) {
        throw const FallaRegla('Un corredor no puede retroceder');
      }
    }

    final List<UbicacionCorredor> bases = <UbicacionCorredor>[
      for (final MovimientoCorredor m in movimientos)
        if (_enBase(m.hasta)) m.hasta,
    ];
    if (bases.length != bases.toSet().length) {
      throw const FallaRegla(
        'Dos corredores no pueden quedar en la misma base',
      );
    }

    // Nadie rebasa a otro: ordenados de atrás hacia adelante por su origen,
    // los destinos no pueden ir en orden decreciente.
    final List<MovimientoCorredor> vivos =
        movimientos
            .where((MovimientoCorredor m) => m.hasta != UbicacionCorredor.out)
            .toList()
          ..sort(
            (MovimientoCorredor a, MovimientoCorredor b) =>
                _rango(a.desde).compareTo(_rango(b.desde)),
          );
    for (int i = 1; i < vivos.length; i++) {
      if (_rango(vivos[i].hasta) < _rango(vivos[i - 1].hasta)) {
        throw const FallaRegla('Un corredor no puede rebasar a otro');
      }
    }
  }

  /// Totales de la jugada y reglas que dependen de los outs.
  static Jugada _construirJugada(
    SituacionJuego situacion,
    TipoResultado resultado,
    String bateadorId,
    List<MovimientoCorredor> movimientos,
  ) {
    final int outs = movimientos
        .where((MovimientoCorredor m) => m.hasta == UbicacionCorredor.out)
        .length;
    final int carreras = movimientos
        .where((MovimientoCorredor m) => m.hasta == UbicacionCorredor.home)
        .length;
    final bool bateadorOut = movimientos.any(
      (MovimientoCorredor m) =>
          m.desde == UbicacionCorredor.bateo &&
          m.hasta == UbicacionCorredor.out,
    );

    if (situacion.outs + outs > 3) {
      throw const FallaRegla('La jugada pasa de tres outs en la mitad');
    }
    // Si el bateador hace el tercer out, ninguna carrera de esa jugada cuenta.
    if (situacion.outs + outs >= 3 && bateadorOut && carreras > 0) {
      throw const FallaRegla(
        'No se anota carrera en la jugada en que el bateador hace el tercer out',
      );
    }

    // Reglas propias de los resultados de la fase 6h. Se comprueban también al
    // releer eventos guardados.
    if (resultado == TipoResultado.elevadoSacrificio) {
      if (situacion.outs >= 2) {
        throw const FallaRegla(
          'No hay elevado de sacrificio con dos outs: sería el tercer out',
        );
      }
      if (!bateadorOut) {
        throw const FallaRegla(
          'En un elevado de sacrificio el bateador es out',
        );
      }
      if (carreras == 0) {
        throw const FallaRegla(
          'Un elevado de sacrificio necesita que anote al menos una carrera',
        );
      }
    }
    if (resultado == TipoResultado.jugadaSeleccion) {
      if (situacion.bases.estaVacia) {
        throw const FallaRegla(
          'Una jugada de selección necesita al menos un corredor en base',
        );
      }
      final UbicacionCorredor destinoDelBateador = movimientos
          .singleWhere(
            (MovimientoCorredor m) => m.desde == UbicacionCorredor.bateo,
          )
          .hasta;
      if (destinoDelBateador != UbicacionCorredor.primera) {
        throw const FallaRegla(
          'En una jugada de selección el bateador llega a primera',
        );
      }
      // Se asume un out forzado: si hace el tercer out, ninguna carrera cuenta.
      if (situacion.outs + outs >= 3 && carreras > 0) {
        throw const FallaRegla(
          'No se anota carrera si la jugada de selección hace el tercer out',
        );
      }
    }

    return Jugada(
      resultado: resultado,
      bateadorId: bateadorId,
      movimientos: List<MovimientoCorredor>.unmodifiable(movimientos),
      outsGenerados: outs,
      carrerasAnotadas: carreras,
      carrerasImpulsadas: _impulsadas(resultado, outs, carreras),
    );
  }

  /// Carreras impulsadas por defecto: las anotadas en la jugada, salvo error o
  /// doble play (dos o más outs). Regla por confirmar con el usuario.
  static int _impulsadas(TipoResultado resultado, int outs, int carreras) =>
      (resultado == TipoResultado.error || outs >= 2) ? 0 : carreras;

  // ---------------------------------------------------------------------
  // Aplicar y derivar
  // ---------------------------------------------------------------------

  /// Situación después de la [jugada].
  ///
  /// Con el tercer out termina la mitad: se limpian las bases, los outs vuelven
  /// a 0 y avanza la entrada.
  static SituacionJuego aplicar(SituacionJuego situacion, Jugada jugada) {
    final int outs = situacion.outs + jugada.outsGenerados;
    final int carreras = situacion.carrerasNosotros + jugada.carrerasAnotadas;
    // Un robo no es un turno al bat: el bateador sigue siendo el mismo (y, si
    // el out al robar cierra la mitad, abre la siguiente).
    final int turnos =
        situacion.turnosAlBat + (jugada.resultado.esRobo ? 0 : 1);

    if (outs >= 3) {
      return SituacionJuego(
        entrada: situacion.entrada + 1,
        turnosAlBat: turnos,
        carrerasNosotros: carreras,
      );
    }
    return SituacionJuego(
      entrada: situacion.entrada,
      outs: outs,
      bases: jugada.resultado.esRobo
          ? _basesTrasRobo(situacion.bases, jugada.movimientos.single)
          : Bases.desde(<UbicacionCorredor, String>{
              for (final MovimientoCorredor m in jugada.movimientos)
                if (_enBase(m.hasta)) m.hasta: m.jugadorId,
            }),
      turnosAlBat: turnos,
      carrerasNosotros: carreras,
    );
  }

  /// Las bases después de un robo: solo se mueve el corredor del [robo].
  static Bases _basesTrasRobo(Bases bases, MovimientoCorredor robo) =>
      Bases.desde(<UbicacionCorredor, String>{
        for (final (UbicacionCorredor base, String id) in bases.ocupadas)
          if (id != robo.jugadorId) base: id,
        if (_enBase(robo.hasta)) robo.hasta: robo.jugadorId,
      });

  /// Situación después de un evento ya guardado. Los movimientos guardados son
  /// la fuente de verdad (un cambio futuro de reglas no reescribe el pasado).
  ///
  /// Lanza [FallaRegla] si el evento no encaja con la situación: señal de datos
  /// dañados, que la pantalla debe mostrar como error y no ocultar.
  static SituacionJuego aplicarEvento(SituacionJuego situacion, EventoTurno e) {
    if (e.entrada != situacion.entrada || e.outsAntes != situacion.outs) {
      throw FallaRegla(
        'El evento ${e.secuencia} no encaja: esperaba entrada '
        '${situacion.entrada} con ${situacion.outs} outs',
      );
    }
    final Jugada jugada;
    if (e.resultado.esRobo) {
      jugada = _construirRobo(
        situacion,
        e.resultado,
        e.jugadorId,
        e.movimientos,
      );
    } else {
      _validarMovimientos(situacion, e.jugadorId, e.movimientos);
      jugada = _construirJugada(
        situacion,
        e.resultado,
        e.jugadorId,
        e.movimientos,
      );
    }
    if (jugada.outsGenerados != e.outsGenerados ||
        jugada.carrerasAnotadas != e.carrerasAnotadas) {
      throw FallaRegla(
        'El evento ${e.secuencia} tiene totales que no coinciden con sus '
        'movimientos',
      );
    }
    return aplicar(situacion, jugada);
  }

  /// Situación actual a partir de los eventos vigentes (sin los deshechos).
  static SituacionJuego derivar(Iterable<EventoTurno> eventos) {
    final List<EventoTurno> ordenados = eventos.toList()
      ..sort(
        (EventoTurno a, EventoTurno b) => a.secuencia.compareTo(b.secuencia),
      );
    SituacionJuego situacion = const SituacionJuego();
    for (final EventoTurno e in ordenados) {
      situacion = aplicarEvento(situacion, e);
    }
    return situacion;
  }

  /// Evento listo para guardar: la [jugada] más el contexto en que ocurrió.
  /// La secuencia la asigna el repositorio.
  static NuevoEventoTurno construirEvento({
    required String juegoId,
    required Mitad mitad,
    required SituacionJuego situacion,
    required Jugada jugada,
  }) => NuevoEventoTurno(
    juegoId: juegoId,
    jugadorId: jugada.bateadorId,
    resultado: jugada.resultado,
    entrada: situacion.entrada,
    mitad: mitad,
    outsAntes: situacion.outs,
    outsGenerados: jugada.outsGenerados,
    carrerasAnotadas: jugada.carrerasAnotadas,
    carrerasImpulsadas: jugada.carrerasImpulsadas,
    movimientos: jugada.movimientos,
  );
}
