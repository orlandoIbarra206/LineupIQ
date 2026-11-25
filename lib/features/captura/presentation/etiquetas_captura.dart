import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../domain/maquina_juego.dart';
import '../domain/situacion_juego.dart';

/// Textos de la captura en vivo.
extension EtiquetasCaptura on AppLocalizations {
  /// Código corto del resultado, como en el botón: "1B", "K", "Out".
  String codigoResultado(TipoResultado r) => switch (r) {
    TipoResultado.sencillo => resultadoCodigoSencillo,
    TipoResultado.doble => resultadoCodigoDoble,
    TipoResultado.triple => resultadoCodigoTriple,
    TipoResultado.homerun => resultadoCodigoHomerun,
    TipoResultado.basePorBolas => resultadoCodigoBasePorBolas,
    TipoResultado.ponche => resultadoCodigoPonche,
    TipoResultado.out => resultadoCodigoOut,
    TipoResultado.error => resultadoCodigoError,
    TipoResultado.bateadorGolpeado => resultadoCodigoBateadorGolpeado,
    TipoResultado.elevadoSacrificio => resultadoCodigoElevadoSacrificio,
    TipoResultado.jugadaSeleccion => resultadoCodigoJugadaSeleccion,
    TipoResultado.roboDeBase => resultadoCodigoRoboDeBase,
    TipoResultado.atrapadoRobando => resultadoCodigoAtrapadoRobando,
  };

  /// Nombre completo del resultado, para el lector de pantalla y los avisos.
  String nombreResultado(TipoResultado r) => switch (r) {
    TipoResultado.sencillo => resultadoNombreSencillo,
    TipoResultado.doble => resultadoNombreDoble,
    TipoResultado.triple => resultadoNombreTriple,
    TipoResultado.homerun => resultadoNombreHomerun,
    TipoResultado.basePorBolas => resultadoNombreBasePorBolas,
    TipoResultado.ponche => resultadoNombrePonche,
    TipoResultado.out => resultadoNombreOut,
    TipoResultado.error => resultadoNombreError,
    TipoResultado.bateadorGolpeado => resultadoNombreBateadorGolpeado,
    TipoResultado.elevadoSacrificio => resultadoNombreElevadoSacrificio,
    TipoResultado.jugadaSeleccion => resultadoNombreJugadaSeleccion,
    TipoResultado.roboDeBase => resultadoNombreRoboDeBase,
    TipoResultado.atrapadoRobando => resultadoNombreAtrapadoRobando,
  };

  /// Qué le falta a la situación para poder anotar [r], para el lector de
  /// pantalla cuando el botón está deshabilitado. `null` si no hay restricción.
  String? motivoNoDisponible(TipoResultado r) => switch (r) {
    TipoResultado.elevadoSacrificio => resultadoNoDisponibleElevadoSacrificio,
    TipoResultado.jugadaSeleccion => resultadoNoDisponibleJugadaSeleccion,
    _ => null,
  };

  String etiquetaBase(UbicacionCorredor base) => switch (base) {
    UbicacionCorredor.primera => baseEtiquetaPrimera,
    UbicacionCorredor.segunda => baseEtiquetaSegunda,
    UbicacionCorredor.tercera => baseEtiquetaTercera,
    UbicacionCorredor.bateo => '',
    UbicacionCorredor.home => destinoAnota,
    UbicacionCorredor.out => destinoOut,
  };

  String etiquetaMitad(Mitad mitad) =>
      mitad == Mitad.alta ? mitadAlta : mitadBaja;
}

/// Orden de los resultados en la cuadrícula: los ocho del diseño en 4 × 2 y,
/// en una tercera fila, HBP, SF y FC.
const List<TipoResultado> resultadosEnCuadricula = <TipoResultado>[
  TipoResultado.sencillo,
  TipoResultado.doble,
  TipoResultado.triple,
  TipoResultado.homerun,
  TipoResultado.basePorBolas,
  TipoResultado.ponche,
  TipoResultado.out,
  TipoResultado.error,
  TipoResultado.bateadorGolpeado,
  TipoResultado.elevadoSacrificio,
  TipoResultado.jugadaSeleccion,
];

/// Opciones de la cuadrícula, con el código corto visible y el nombre completo
/// para el lector de pantalla. Con [situacion], los resultados que no se
/// pueden anotar ahora (ver [MaquinaJuego.puedeRegistrar]) quedan
/// deshabilitados y explican por qué.
List<LiqResultOption> opcionesDeResultado(
  AppLocalizations l10n, {
  SituacionJuego? situacion,
}) => <LiqResultOption>[
  for (final TipoResultado r in resultadosEnCuadricula)
    _opcion(l10n, r, situacion),
];

LiqResultOption _opcion(
  AppLocalizations l10n,
  TipoResultado r,
  SituacionJuego? situacion,
) {
  final bool disponible =
      situacion == null || MaquinaJuego.puedeRegistrar(situacion, r);
  return LiqResultOption(
    label: l10n.codigoResultado(r),
    semanticLabel: disponible
        ? l10n.nombreResultado(r)
        : (l10n.motivoNoDisponible(r) ?? l10n.nombreResultado(r)),
    enabled: disponible,
  );
}
