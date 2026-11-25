/// Enumeraciones del dominio. Cada una tiene un código de texto estable que es
/// lo que se guarda en la base de datos: nunca el índice numérico ni el nombre
/// de Dart, para poder renombrar sin migrar datos.
library;

T _deCodigo<T>(List<T> valores, String Function(T) codigo, String texto) {
  for (final T v in valores) {
    if (codigo(v) == texto) return v;
  }
  throw FormatException('Código desconocido para $T: "$texto"');
}

/// Modalidad del juego.
enum TipoJuego {
  fastpitch('FASTPITCH'),
  slowpitch('SLOWPITCH');

  const TipoJuego(this.codigo);
  final String codigo;

  static TipoJuego deCodigo(String texto) =>
      _deCodigo(values, (TipoJuego v) => v.codigo, texto);
}

/// Posición defensiva de un jugador.
///
/// `DH` (bateador designado) y `EF` (jardinero extra) existen sobre todo en
/// slowpitch. La lista está por confirmar con las reglas de la liga.
enum Posicion {
  pitcher('P'),
  catcher('C'),
  primeraBase('1B'),
  segundaBase('2B'),
  terceraBase('3B'),
  shortstop('SS'),
  jardinIzquierdo('LF'),
  jardinCentral('CF'),
  jardinDerecho('RF'),
  bateadorDesignado('DH'),
  jardineroExtra('EF');

  const Posicion(this.codigo);
  final String codigo;

  static Posicion deCodigo(String texto) =>
      _deCodigo(values, (Posicion v) => v.codigo, texto);
}

/// Filtro Temporada / Amistosos.
enum CategoriaJuego {
  temporada('TEMPORADA'),
  amistoso('AMISTOSO');

  const CategoriaJuego(this.codigo);
  final String codigo;

  static CategoriaJuego deCodigo(String texto) =>
      _deCodigo(values, (CategoriaJuego v) => v.codigo, texto);
}

/// Ciclo de vida de un juego.
///
/// Programado → En curso → Finalizado, o Programado → Cancelado. Un juego en
/// curso no se cancela: se termina.
enum EstadoJuego {
  programado('PROGRAMADO'),
  enCurso('EN_CURSO'),
  finalizado('FINALIZADO'),
  cancelado('CANCELADO');

  const EstadoJuego(this.codigo);
  final String codigo;

  static EstadoJuego deCodigo(String texto) =>
      _deCodigo(values, (EstadoJuego v) => v.codigo, texto);

  /// Transiciones permitidas.
  bool puedePasarA(EstadoJuego destino) => switch (this) {
    EstadoJuego.programado =>
      destino == EstadoJuego.enCurso || destino == EstadoJuego.cancelado,
    EstadoJuego.enCurso => destino == EstadoJuego.finalizado,
    EstadoJuego.finalizado || EstadoJuego.cancelado => false,
  };
}

/// Mitad de una entrada.
enum Mitad {
  alta('ALTA'),
  baja('BAJA');

  const Mitad(this.codigo);
  final String codigo;

  static Mitad deCodigo(String texto) =>
      _deCodigo(values, (Mitad v) => v.codigo, texto);
}

/// Resultado de un turno al bat: los ocho del diseño entregado y, desde la
/// fase 6h, tres más. Desde la 6j también los dos de un corredor que intenta
/// robar ([roboDeBase] y [atrapadoRobando]), que **no son turno al bat**.
///
/// Los códigos son texto estable, así que añadir resultados no exige migrar la
/// base de datos.
enum TipoResultado {
  sencillo('SENCILLO'),
  doble('DOBLE'),
  triple('TRIPLE'),
  homerun('HOMERUN'),
  basePorBolas('BASE_POR_BOLAS'),
  ponche('PONCHE'),
  out('OUT'),
  error('ERROR'),

  /// Bateador golpeado (HBP): llega a primera como en una base por bolas. No
  /// es turno oficial al bat.
  bateadorGolpeado('BATEADOR_GOLPEADO'),

  /// Elevado de sacrificio (SF): el bateador es out y, con menos de dos outs,
  /// anota un corredor. No es turno oficial al bat.
  elevadoSacrificio('ELEVADO_SACRIFICIO'),

  /// Jugada de selección (FC, *fielder's choice*): el bateador llega a primera
  /// porque la defensa eligió sacar a otro corredor. Sí es turno oficial al bat
  /// y no es hit.
  jugadaSeleccion('JUGADA_SELECCION'),

  /// Robo de base (SB): un corredor avanza una base por su cuenta. No es turno
  /// al bat: el bateador sigue siendo el mismo y el evento es del corredor.
  roboDeBase('ROBO_BASE'),

  /// Out al intentar robar (CS): el corredor es out. Tampoco es turno al bat.
  atrapadoRobando('ATRAPADO_ROBANDO');

  const TipoResultado(this.codigo);
  final String codigo;

  /// Los robos no son turno al bat: no avanzan el orden, no cuentan como AB ni
  /// como aparición al plato, y el jugador del evento es el corredor.
  bool get esRobo => this == roboDeBase || this == atrapadoRobando;

  static TipoResultado deCodigo(String texto) =>
      _deCodigo(values, (TipoResultado v) => v.codigo, texto);
}

/// Dónde está un corredor antes o después de una jugada.
enum UbicacionCorredor {
  /// Todavía en el cajón de bateo (origen del bateador).
  bateo('BATEO'),
  primera('B1'),
  segunda('B2'),
  tercera('B3'),
  home('HOME'),

  /// Eliminado en la jugada.
  out('OUT');

  const UbicacionCorredor(this.codigo);
  final String codigo;

  static UbicacionCorredor deCodigo(String texto) =>
      _deCodigo(values, (UbicacionCorredor v) => v.codigo, texto);
}
