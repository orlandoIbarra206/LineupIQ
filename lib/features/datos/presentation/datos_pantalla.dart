import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../juegos/presentation/etiquetas_juego.dart';
import 'datos_providers.dart';
import 'datos_view_model.dart';

/// Respaldo y datos: hacer el respaldo cifrado de todo el equipo, cómo
/// restaurarlo en otro teléfono y exportar hojas de cálculo (CSV).
class DatosPantalla extends ConsumerWidget {
  const DatosPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final DatosEstado estado = ref.watch(datosAccionesProvider);
    final DateTime? ultimo = ref.watch(ultimoRespaldoProvider).value;
    final bool ocupado = estado.enProceso != null;
    final DatosAcciones acciones = ref.read(datosAccionesProvider.notifier);

    final String? textoError = switch (estado.error) {
      ErrorDatos.respaldo => l10n.errorDatosRespaldo,
      ErrorDatos.exportar => l10n.errorDatosExportar,
      ErrorDatos.compartir => l10n.errorDatosCompartir,
      null => null,
    };

    Widget hoja({
      required AccionDatos que,
      required String titulo,
      required String descripcion,
    }) {
      final bool enProceso = estado.enProceso == que;
      return Padding(
        padding: EdgeInsets.only(bottom: tokens.space.s8),
        child: LiqCard(
          key: ValueKey<String>('exportar-${que.name}'),
          onTap: ocupado
              ? null
              : () =>
                    acciones.exportar(que, texto: l10n.datosHojaTextoCompartir),
          semanticLabel: '$titulo. $descripcion',
          child: ExcludeSemantics(
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.table_chart_outlined,
                  size: 22,
                  color: tokens.colors.accent,
                ),
                SizedBox(width: tokens.space.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(titulo, style: tokens.text.bodyStrong),
                      SizedBox(height: tokens.space.s4),
                      Text(
                        enProceso ? l10n.datosPreparando : descripcion,
                        style: tokens.text.bodySmall,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.ios_share, size: 22, color: tokens.colors.textMuted),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                tokens.space.s12,
                tokens.space.s12,
                tokens.space.s20,
                tokens.space.s24,
              ),
              children: <Widget>[
                LiqEncabezadoAtras(
                  titulo: l10n.tituloDatos,
                  etiquetaVolver: l10n.botonVolver,
                  onVolver: () => context.pop(),
                ),
                SizedBox(height: tokens.space.s24),
                Padding(
                  padding: EdgeInsets.only(left: tokens.space.s8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (textoError != null) ...<Widget>[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            textoError,
                            key: const ValueKey<String>('error-datos'),
                            style: tokens.text.bodySmall.copyWith(
                              color: tokens.colors.dangerOnTint,
                            ),
                          ),
                        ),
                        SizedBox(height: tokens.space.s16),
                      ],
                      _Seccion(
                        titulo: l10n.datosRespaldoTitulo,
                        child: LiqCard(
                          key: const ValueKey<String>('datos-respaldo'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Text(
                                l10n.datosRespaldoDescripcion,
                                style: tokens.text.bodySmall,
                              ),
                              SizedBox(height: tokens.space.s8),
                              Text(
                                l10n.datosRespaldoNota,
                                style: tokens.text.bodySmall,
                              ),
                              SizedBox(height: tokens.space.s12),
                              Text(
                                ultimo == null
                                    ? l10n.datosSinRespaldo
                                    : l10n.datosUltimoRespaldo(
                                        l10n.juegoFechaHora(
                                          formatearFecha(
                                            context,
                                            ultimo.toLocal(),
                                          ),
                                          formatearHora(
                                            context,
                                            ultimo.toLocal(),
                                          ),
                                        ),
                                      ),
                                key: const ValueKey<String>('ultimo-respaldo'),
                                style: tokens.text.bodyStrong,
                              ),
                              SizedBox(height: tokens.space.s16),
                              LiqButton.primary(
                                key: const ValueKey<String>('hacer-respaldo'),
                                label: estado.enProceso == AccionDatos.respaldo
                                    ? l10n.datosPreparando
                                    : l10n.botonHacerRespaldo,
                                icon: Icons.ios_share,
                                onPressed: ocupado
                                    ? null
                                    : () => acciones.hacerRespaldo(
                                        texto: l10n.datosRespaldoTextoCompartir,
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: tokens.space.s24),
                      _Seccion(
                        titulo: l10n.datosRestaurarTitulo,
                        child: LiqCard(
                          child: Text(
                            l10n.datosRestaurarDescripcion,
                            style: tokens.text.bodySmall,
                          ),
                        ),
                      ),
                      SizedBox(height: tokens.space.s24),
                      _Seccion(
                        titulo: l10n.datosHojasTitulo,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: tokens.space.s12,
                              ),
                              child: Text(
                                l10n.datosHojasDescripcion,
                                style: tokens.text.bodySmall,
                              ),
                            ),
                            hoja(
                              que: AccionDatos.estadisticas,
                              titulo: l10n.datosHojaEstadisticas,
                              descripcion:
                                  l10n.datosHojaEstadisticasDescripcion,
                            ),
                            hoja(
                              que: AccionDatos.juegos,
                              titulo: l10n.datosHojaJuegos,
                              descripcion: l10n.datosHojaJuegosDescripcion,
                            ),
                            hoja(
                              que: AccionDatos.turnos,
                              titulo: l10n.datosHojaTurnos,
                              descripcion: l10n.datosHojaTurnosDescripcion,
                            ),
                          ],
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

/// Título de sección (con rol de encabezado para el lector de pantalla) y su
/// contenido.
class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.child});

  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(titulo.toUpperCase(), style: tokens.text.caption),
        ),
        SizedBox(height: tokens.space.s8),
        child,
      ],
    );
  }
}
