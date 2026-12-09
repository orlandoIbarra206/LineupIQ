import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/proveedores.dart';
import '../../../app/rutas.dart';
import '../../../core/domain/acceso.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../equipo/presentation/etiquetas_equipo.dart';
import '../../nube/presentation/seccion_nube.dart';
import 'ajustes_providers.dart';
import 'ajustes_view_model.dart';

/// Ajustes: la sesión local, el equipo y las preferencias de la app.
class AjustesPantalla extends ConsumerWidget {
  const AjustesPantalla({super.key});

  Future<void> _cerrarSesion(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = context.l10n;
    final bool confirmado = await mostrarDialogoConfirmacion(
      context,
      titulo: l10n.confirmarCerrarSesionTitulo,
      mensaje: l10n.confirmarCerrarSesionMensaje,
      etiquetaConfirmar: l10n.botonConfirmarCerrarSesion,
      etiquetaCancelar: l10n.botonCancelar,
    );
    if (!confirmado || !context.mounted) return;
    await ref.read(ajustesProvider.notifier).cerrarSesion();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final EstadoAcceso? acceso = ref.watch(accesoProvider).value;
    final String? usuario = acceso is Abierta ? acceso.usuario : null;
    final Equipo? equipo = ref.watch(equipoActivoProvider).value;
    final bool vibracion = ref.watch(vibracionActivaProvider).value ?? true;
    final int bloqueoMinutos =
        ref.watch(bloqueoMinutosProvider).value ?? bloqueoPorOmision;
    final ErrorAjustes? error = ref.watch(ajustesProvider);

    final String? textoError = switch (error) {
      ErrorAjustes.cerrarSesion => l10n.errorCerrarSesion,
      ErrorAjustes.preferencia => l10n.errorGuardarAjuste,
      null => null,
    };

    // Ajustes se abre sobre las pestañas, pero tras desbloquear la app vuelve a
    // abrirse sola y sin nada debajo: entonces "volver" lleva a Inicio.
    final bool puedeVolver = context.canPop();
    void volver() => puedeVolver ? context.pop() : context.go(Rutas.inicio);

    return PopScope(
      canPop: puedeVolver,
      onPopInvokedWithResult: (bool volvio, _) {
        if (!volvio) context.go(Rutas.inicio);
      },
      child: Scaffold(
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
                    titulo: l10n.tituloAjustes,
                    etiquetaVolver: l10n.botonVolver,
                    onVolver: volver,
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
                              style: tokens.text.bodySmall.copyWith(
                                color: tokens.colors.dangerOnTint,
                              ),
                            ),
                          ),
                          SizedBox(height: tokens.space.s16),
                        ],
                        if (usuario != null) ...<Widget>[
                          _Seccion(
                            titulo: l10n.ajustesSeccionSesion,
                            child: _TarjetaSesion(
                              usuario: usuario,
                              onCerrar: () => _cerrarSesion(context, ref),
                            ),
                          ),
                          SizedBox(height: tokens.space.s24),
                        ],
                        _Seccion(
                          titulo: l10n.ajustesSeccionNube,
                          child: const SeccionNube(),
                        ),
                        SizedBox(height: tokens.space.s24),
                        if (equipo != null) ...<Widget>[
                          _Seccion(
                            titulo: l10n.ajustesSeccionEquipo,
                            child: _TarjetaEquipo(equipo: equipo),
                          ),
                          SizedBox(height: tokens.space.s24),
                        ],
                        _Seccion(
                          titulo: l10n.ajustesSeccionSeguridad,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              _TarjetaBloqueo(
                                minutos: bloqueoMinutos,
                                onChanged: (int m) => ref
                                    .read(ajustesProvider.notifier)
                                    .cambiarBloqueo(m),
                              ),
                              SizedBox(height: tokens.space.s12),
                              LiqCard(
                                key: const ValueKey<String>(
                                  'ajustes-seguridad',
                                ),
                                onTap: () =>
                                    context.push(Rutas.ajustesSeguridad),
                                semanticLabel: l10n.ajustesSeguridadFila,
                                child: ExcludeSemantics(
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.lock_outline,
                                        size: 22,
                                        color: tokens.colors.accent,
                                      ),
                                      SizedBox(width: tokens.space.s12),
                                      Expanded(
                                        child: Text(
                                          l10n.ajustesSeguridadFila,
                                          style: tokens.text.bodyStrong,
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right,
                                        size: 24,
                                        color: tokens.colors.textMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: tokens.space.s24),
                        _Seccion(
                          titulo: l10n.ajustesSeccionDatos,
                          child: LiqCard(
                            key: const ValueKey<String>('ajustes-datos'),
                            onTap: () => context.push(Rutas.ajustesDatos),
                            semanticLabel: l10n.ajustesDatosFila,
                            child: ExcludeSemantics(
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.backup_outlined,
                                    size: 22,
                                    color: tokens.colors.accent,
                                  ),
                                  SizedBox(width: tokens.space.s12),
                                  Expanded(
                                    child: Text(
                                      l10n.ajustesDatosFila,
                                      style: tokens.text.bodyStrong,
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right,
                                    size: 24,
                                    color: tokens.colors.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: tokens.space.s24),
                        _Seccion(
                          titulo: l10n.ajustesSeccionPreferencias,
                          child: LiqCard(
                            padding: EdgeInsets.symmetric(
                              horizontal: tokens.space.s16,
                              vertical: tokens.space.s12,
                            ),
                            child: LiqFilaInterruptor(
                              key: const ValueKey<String>('ajuste-vibracion'),
                              titulo: l10n.ajustesVibracionTitulo,
                              descripcion: l10n.ajustesVibracionDescripcion,
                              valor: vibracion,
                              onChanged: (bool activa) => ref
                                  .read(ajustesProvider.notifier)
                                  .cambiarVibracion(activa),
                            ),
                          ),
                        ),
                        SizedBox(height: tokens.space.s24),
                        _Seccion(
                          titulo: l10n.ajustesSeccionAcerca,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                l10n.ajustesAcercaPrivacidad,
                                style: tokens.text.bodySmall,
                              ),
                              SizedBox(height: tokens.space.s8),
                              Text(
                                l10n.ajustesAcercaLimite,
                                style: tokens.text.bodySmall,
                              ),
                              SizedBox(height: tokens.space.s8),
                              Text(
                                l10n.ajustesAcercaRespaldo,
                                style: tokens.text.bodySmall,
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

/// Cuánto tiempo fuera de la app antes de pedir otra vez la contraseña.
class _TarjetaBloqueo extends StatelessWidget {
  const _TarjetaBloqueo({required this.minutos, required this.onChanged});

  final int minutos;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final List<String> etiquetas = <String>[
      l10n.bloqueoAlSalir,
      l10n.bloqueoUnMinuto,
      l10n.bloqueoCincoMinutos,
      l10n.bloqueoQuinceMinutos,
    ];

    return LiqCard(
      key: const ValueKey<String>('ajustes-bloqueo'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.ajustesBloqueoTitulo, style: tokens.text.bodyStrong),
          SizedBox(height: tokens.space.s4),
          Text(l10n.ajustesBloqueoDescripcion, style: tokens.text.bodySmall),
          SizedBox(height: tokens.space.s12),
          LiqSegmentedControl(
            options: etiquetas,
            selectedIndex: opcionesBloqueoMinutos.indexOf(minutos).clamp(0, 3),
            onChanged: (int i) => onChanged(opcionesBloqueoMinutos[i]),
          ),
        ],
      ),
    );
  }
}

class _TarjetaSesion extends StatelessWidget {
  const _TarjetaSesion({required this.usuario, required this.onCerrar});

  final String usuario;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;

    return LiqCard(
      key: const ValueKey<String>('ajustes-sesion'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              LiqAvatar(name: usuario),
              SizedBox(width: tokens.space.s12),
              Expanded(
                child: Text(
                  usuario,
                  style: tokens.text.bodyStrong,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: tokens.space.s12),
          Text(l10n.ajustesSesionNota, style: tokens.text.bodySmall),
          SizedBox(height: tokens.space.s16),
          LiqButton.secondary(
            key: const ValueKey<String>('cerrar-sesion'),
            label: l10n.botonCerrarSesion,
            icon: Icons.logout,
            onPressed: onCerrar,
          ),
        ],
      ),
    );
  }
}

class _TarjetaEquipo extends StatelessWidget {
  const _TarjetaEquipo({required this.equipo});

  final Equipo equipo;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final String modalidad = l10n.etiquetaModalidad(equipo.tipoJuego);

    return LiqCard(
      key: const ValueKey<String>('ajustes-equipo'),
      onTap: () => context.push(Rutas.ajustesEquipo),
      semanticLabel: l10n.ajustesEquipoSemantica(equipo.nombre, modalidad),
      child: ExcludeSemantics(
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                equipo.nombre,
                style: tokens.text.bodyStrong,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: tokens.space.s12),
            LiqStatusPill(label: modalidad, tone: LiqPillTone.accent),
            SizedBox(width: tokens.space.s8),
            Icon(Icons.chevron_right, size: 24, color: tokens.colors.textMuted),
          ],
        ),
      ),
    );
  }
}
