import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';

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

/// Orden de los resultados en la cuadrícula de 4 × 2 del diseño.
const List<TipoResultado> resultadosEnCuadricula = <TipoResultado>[
  TipoResultado.sencillo,
  TipoResultado.doble,
  TipoResultado.triple,
  TipoResultado.homerun,
  TipoResultado.basePorBolas,
  TipoResultado.ponche,
  TipoResultado.out,
  TipoResultado.error,
];

/// Opciones de la cuadrícula, con el código corto visible y el nombre completo
/// para el lector de pantalla.
List<LiqResultOption> opcionesDeResultado(AppLocalizations l10n) =>
    <LiqResultOption>[
      for (final TipoResultado r in resultadosEnCuadricula)
        LiqResultOption(
          label: l10n.codigoResultado(r),
          semanticLabel: l10n.nombreResultado(r),
        ),
    ];
