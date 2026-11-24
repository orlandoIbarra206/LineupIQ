import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../juegos/domain/box_score.dart';
import '../../juegos/presentation/box_score_providers.dart';
import '../domain/formato_exportacion.dart';
import '../domain/textos_box_score.dart';
import 'exportar_acciones_view_model.dart';
import 'tarjeta_box_score.dart';
import 'textos_exportacion.dart';

/// Compartir el box score de un juego terminado como imagen (para WhatsApp) o
/// como PDF (para guardar o imprimir). Muestra una vista previa de lo que se
/// va a enviar.
class ExportarPantalla extends ConsumerStatefulWidget {
  const ExportarPantalla({super.key, required this.juegoId});

  final String juegoId;

  @override
  ConsumerState<ExportarPantalla> createState() => _ExportarPantallaState();
}

class _ExportarPantallaState extends ConsumerState<ExportarPantalla> {
  final GlobalKey _claveTarjeta = GlobalKey();
  final GlobalKey _claveBoton = GlobalKey();
  FormatoExportacion _formato = FormatoExportacion.imagen;

  /// Dónde está el botón en la pantalla. En iPad el menú de compartir se ancla
  /// a ese rectángulo; en el teléfono se ignora.
  Rect? _origenDelBoton() {
    final RenderObject? caja = _claveBoton.currentContext?.findRenderObject();
    if (caja is! RenderBox || !caja.hasSize) return null;
    return caja.localToGlobal(Offset.zero) & caja.size;
  }

  void _elegir(FormatoExportacion formato) {
    if (formato == _formato) return;
    ref.read(exportarAccionesProvider.notifier).limpiarError();
    setState(() => _formato = formato);
  }

  Future<void> _compartir(DatosBoxScore datos, TextosBoxScore textos) {
    final AppLocalizations l10n = context.l10n;
    return ref
        .read(exportarAccionesProvider.notifier)
        .compartir(
          formato: _formato,
          datos: datos,
          textos: textos,
          claveTarjeta: _claveTarjeta,
          texto: l10n.exportarTextoCompartido(textos.titulo, textos.detalle),
          origen: _origenDelBoton(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<DatosBoxScore> datos = ref.watch(
      datosBoxScoreProvider(widget.juegoId),
    );

    Widget mensaje(IconData icono, String titulo, String texto) => Scaffold(
      body: SafeArea(
        child: LiqEmptyState(
          icon: icono,
          title: titulo,
          message: texto,
          action: LiqButton.secondary(
            label: l10n.botonVolver,
            expanded: false,
            onPressed: () => context.pop(),
          ),
        ),
      ),
    );

    return switch (datos) {
      AsyncData(value: final DatosBoxScore d)
          when d.juego.estado == EstadoJuego.finalizado =>
        _contenido(context, d),
      AsyncData() => mensaje(
        Icons.sports_baseball_outlined,
        l10n.exportarNoDisponibleTitulo,
        l10n.exportarNoDisponibleMensaje,
      ),
      AsyncError() => mensaje(
        Icons.error_outline,
        l10n.errorJuegoNoEncontradoTitulo,
        l10n.errorJuegoNoEncontrado,
      ),
      _ => const Scaffold(body: SizedBox.shrink()),
    };
  }

  Widget _contenido(BuildContext context, DatosBoxScore datos) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final ExportarEstado estado = ref.watch(exportarAccionesProvider);
    final bool enProceso = estado is ExportarEnProceso;
    final TextosBoxScore textos = textosBoxScore(context, datos);
    final String? error = switch (estado) {
      ExportarConError(tipo: ErrorExportar.generar) =>
        l10n.errorExportarGenerar,
      ExportarConError(tipo: ErrorExportar.compartir) =>
        l10n.errorExportarCompartir,
      _ => null,
    };

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: <Widget>[
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      tokens.space.s12,
                      tokens.space.s12,
                      tokens.space.s20,
                      tokens.space.s16,
                    ),
                    children: <Widget>[
                      LiqEncabezadoAtras(
                        titulo: l10n.exportarTitulo,
                        etiquetaVolver: l10n.botonVolver,
                        onVolver: () => context.pop(),
                      ),
                      SizedBox(height: tokens.space.s8),
                      Padding(
                        padding: EdgeInsets.only(left: tokens.space.s8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text(
                              l10n.exportarSubtitulo,
                              style: tokens.text.bodySmall,
                            ),
                            SizedBox(height: tokens.space.s16),
                            Semantics(
                              container: true,
                              label: l10n.exportarFormatoSemantica,
                              child: LiqSegmentedControl(
                                options: <String>[
                                  l10n.exportarFormatoImagen,
                                  l10n.exportarFormatoPdf,
                                ],
                                selectedIndex: FormatoExportacion.values
                                    .indexOf(_formato),
                                onChanged: (int i) =>
                                    _elegir(FormatoExportacion.values[i]),
                              ),
                            ),
                            SizedBox(height: tokens.space.s8),
                            Text(
                              _formato == FormatoExportacion.imagen
                                  ? l10n.exportarNotaImagen
                                  : l10n.exportarNotaPdf,
                              style: tokens.text.bodySmall,
                            ),
                            SizedBox(height: tokens.space.s16),
                            _VistaPrevia(
                              claveTarjeta: _claveTarjeta,
                              datos: datos,
                              textos: textos,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    tokens.space.s20,
                    tokens.space.s8,
                    tokens.space.s20,
                    tokens.space.s16,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (error != null) ...<Widget>[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            error,
                            style: tokens.text.bodySmall.copyWith(
                              color: tokens.colors.dangerOnTint,
                            ),
                          ),
                        ),
                        SizedBox(height: tokens.space.s8),
                      ],
                      KeyedSubtree(
                        key: _claveBoton,
                        child: LiqButton.primary(
                          key: const ValueKey<String>('compartir-box-score'),
                          label: enProceso
                              ? l10n.exportarPreparando
                              : l10n.botonCompartir,
                          icon: Icons.ios_share,
                          onPressed: enProceso
                              ? null
                              : () => _compartir(datos, textos),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// La tarjeta reducida al ancho de la pantalla. Lo que se captura como imagen
/// es la tarjeta completa, no esta versión reducida.
class _VistaPrevia extends StatelessWidget {
  const _VistaPrevia({
    required this.claveTarjeta,
    required this.datos,
    required this.textos,
  });

  final GlobalKey claveTarjeta;
  final DatosBoxScore datos;
  final TextosBoxScore textos;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;

    return Semantics(
      container: true,
      excludeSemantics: true,
      image: true,
      label: l10n.exportarVistaPreviaSemantica(textos.titulo, textos.resultado),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: tokens.colors.border),
          borderRadius: tokens.radius.all(tokens.radius.lg),
        ),
        child: ClipRRect(
          borderRadius: tokens.radius.all(tokens.radius.lg),
          child: FittedBox(
            fit: BoxFit.fitWidth,
            alignment: Alignment.topCenter,
            child: RepaintBoundary(
              key: claveTarjeta,
              child: TarjetaBoxScore(datos: datos, textos: textos),
            ),
          ),
        ),
      ),
    );
  }
}
