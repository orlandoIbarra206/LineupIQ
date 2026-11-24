import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';

/// Texto en español de las enumeraciones del equipo.
extension EtiquetasEquipo on AppLocalizations {
  String etiquetaPosicion(Posicion posicion) => switch (posicion) {
    Posicion.pitcher => posicionPitcher,
    Posicion.catcher => posicionCatcher,
    Posicion.primeraBase => posicionPrimeraBase,
    Posicion.segundaBase => posicionSegundaBase,
    Posicion.terceraBase => posicionTerceraBase,
    Posicion.shortstop => posicionShortstop,
    Posicion.jardinIzquierdo => posicionJardinIzquierdo,
    Posicion.jardinCentral => posicionJardinCentral,
    Posicion.jardinDerecho => posicionJardinDerecho,
    Posicion.bateadorDesignado => posicionBateadorDesignado,
    Posicion.jardineroExtra => posicionJardineroExtra,
  };

  String etiquetaModalidad(TipoJuego tipo) => switch (tipo) {
    TipoJuego.fastpitch => modalidadFastpitch,
    TipoJuego.slowpitch => modalidadSlowpitch,
  };
}
