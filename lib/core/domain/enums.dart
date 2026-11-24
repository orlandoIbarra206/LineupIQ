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

/// Resultado de un turno al bat (los ocho del diseño entregado).
///
/// HBP, elevado de sacrificio y fielder's choice se añaden en la fase 6h.
enum TipoResultado {
  sencillo('SENCILLO'),
  doble('DOBLE'),
  triple('TRIPLE'),
  homerun('HOMERUN'),
  basePorBolas('BASE_POR_BOLAS'),
  ponche('PONCHE'),
  out('OUT'),
  error('ERROR');

  const TipoResultado(this.codigo);
  final String codigo;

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
