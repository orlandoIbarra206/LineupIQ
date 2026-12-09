import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/acceso.dart';
import '../../../core/errors/falla.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../auth/presentation/etiquetas_acceso.dart';
import '../../nube/presentation/etiquetas_nube.dart';
import 'seguridad_view_model.dart';

/// Seguridad: cambiar la contraseña y generar otro código de recuperación. Las
/// dos acciones piden la contraseña actual aunque la sesión ya esté abierta: así
/// quien encuentre el teléfono desbloqueado no puede cambiarla ni sacar un
/// código.
class SeguridadPantalla extends ConsumerStatefulWidget {
  const SeguridadPantalla({super.key});

  @override
  ConsumerState<SeguridadPantalla> createState() => _SeguridadPantallaState();
}

class _SeguridadPantallaState extends ConsumerState<SeguridadPantalla> {
  final GlobalKey<FormState> _cambioKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _codigoKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _rapidaKey = GlobalKey<FormState>();
  final TextEditingController _actual = TextEditingController();
  final TextEditingController _nueva = TextEditingController();
  final TextEditingController _contrasenaCodigo = TextEditingController();
  final TextEditingController _contrasenaRapida = TextEditingController();

  AutovalidateMode _autovalidarCambio = AutovalidateMode.disabled;

  @override
  void dispose() {
    _actual.dispose();
    _nueva.dispose();
    _contrasenaCodigo.dispose();
    _contrasenaRapida.dispose();
    super.dispose();
  }

  String? _validarActual(String? texto) =>
      (texto ?? '').isEmpty ? context.l10n.errorContrasenaVacia : null;

  String? _validarNueva(String? texto) =>
      mensajeDeContrasena(context.l10n, ReglasContrasena.validar(texto));

  Future<void> _cambiar() async {
    if (!_cambioKey.currentState!.validate()) {
      setState(() => _autovalidarCambio = AutovalidateMode.onUserInteraction);
      return;
    }
    final bool ok = await ref
        .read(seguridadProvider.notifier)
        .cambiarContrasena(actual: _actual.text, nueva: _nueva.text);
    if (ok && mounted) {
      _actual.clear();
      _nueva.clear();
      setState(() => _autovalidarCambio = AutovalidateMode.disabled);
    }
  }

  void _generarCodigo() {
    if (!_codigoKey.currentState!.validate()) return;
    ref.read(seguridadProvider.notifier).generarCodigo(_contrasenaCodigo.text);
  }

  Future<void> _activarRapida() async {
    if (!_rapidaKey.currentState!.validate()) return;
    final bool activada = await ref
        .read(seguridadProvider.notifier)
        .activarEntradaRapida(_contrasenaRapida.text);
    if (activada && mounted) _contrasenaRapida.clear();
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final SeguridadEstado estado = ref.watch(seguridadProvider);
    final EstadoAcceso? acceso = ref.watch(accesoProvider).value;
    final bool rapidaActiva = acceso is Abierta && acceso.entradaRapida;
    final DateTime ahora = ref.watch(relojProvider)();

    // Una contraseña que no sirvió no se deja escrita.
    ref.listen<SeguridadEstado>(seguridadProvider, (_, SeguridadEstado nuevo) {
      if (nuevo.falla != null) {
        switch (nuevo.seccion) {
          case SeccionSeguridad.cambiarContrasena:
            _actual.clear();
          case SeccionSeguridad.entradaRapida:
            _contrasenaRapida.clear();
          case SeccionSeguridad.nuevoCodigo || null:
            _contrasenaCodigo.clear();
        }
      }
    });

    String? mensajeDe(SeccionSeguridad seccion, String generico) {
      if (estado.seccion != seccion || estado.falla == null) return null;
      if (estado.falla is FallaNube) {
        return mensajeDeNube(l10n, estado.falla!, ahora);
      }
      return mensajeDeAcceso(l10n, estado.falla, ahora) ?? generico;
    }

    final String? errorCambio = mensajeDe(
      SeccionSeguridad.cambiarContrasena,
      l10n.errorCambiarContrasena,
    );
    final String? errorCodigo = mensajeDe(
      SeccionSeguridad.nuevoCodigo,
      l10n.errorNuevoCodigo,
    );
    final String? errorRapida =
        estado.seccion == SeccionSeguridad.entradaRapida && estado.falla != null
        ? estado.falla is FallaNoDisponible
              ? l10n.errorRapidaNoDisponible
              : mensajeDeAcceso(l10n, estado.falla, ahora) ??
                    l10n.errorActivarRapida
        : null;
    final bool cambiada =
        estado.seccion == SeccionSeguridad.cambiarContrasena &&
        estado.contrasenaCambiada;

    Widget mensaje(String texto, {required bool esError, Key? key}) => Padding(
      padding: EdgeInsets.only(bottom: tokens.space.s12),
      child: Semantics(
        liveRegion: true,
        child: Text(
          texto,
          key: key,
          style: tokens.text.bodySmall.copyWith(
            color: esError
                ? tokens.colors.dangerOnTint
                : tokens.colors.textPrimary,
          ),
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: FocusTraversalGroup(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  tokens.space.s12,
                  tokens.space.s12,
                  tokens.space.s20,
                  tokens.space.s24,
                ),
                children: <Widget>[
                  LiqEncabezadoAtras(
                    titulo: l10n.tituloSeguridad,
                    etiquetaVolver: l10n.botonVolver,
                    onVolver: () => context.pop(),
                  ),
                  SizedBox(height: tokens.space.s24),
                  Padding(
                    padding: EdgeInsets.only(left: tokens.space.s8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Semantics(
                          header: true,
                          child: Text(
                            l10n.seguridadCambiarTitulo.toUpperCase(),
                            style: tokens.text.caption,
                          ),
                        ),
                        SizedBox(height: tokens.space.s8),
                        Form(
                          key: _cambioKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              LiqCampoContrasena(
                                key: const ValueKey<String>(
                                  'contrasena-actual',
                                ),
                                label: l10n.campoContrasenaActual,
                                controller: _actual,
                                validator: _validarActual,
                                autovalidateMode: _autovalidarCambio,
                                etiquetaMostrar: l10n.accionMostrarContrasena,
                                etiquetaOcultar: l10n.accionOcultarContrasena,
                                textInputAction: TextInputAction.next,
                              ),
                              SizedBox(height: tokens.space.s8),
                              LiqCampoContrasena(
                                key: const ValueKey<String>('contrasena-nueva'),
                                label: l10n.campoContrasenaNueva,
                                controller: _nueva,
                                validator: _validarNueva,
                                autovalidateMode: _autovalidarCambio,
                                ayuda: l10n.cuentaAyudaContrasena,
                                etiquetaMostrar: l10n.accionMostrarContrasena,
                                etiquetaOcultar: l10n.accionOcultarContrasena,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _cambiar(),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: tokens.space.s8),
                        if (errorCambio != null)
                          mensaje(
                            errorCambio,
                            esError: true,
                            key: const ValueKey<String>('mensaje-cambio'),
                          ),
                        if (cambiada)
                          mensaje(
                            l10n.seguridadContrasenaCambiada,
                            esError: false,
                            key: const ValueKey<String>('mensaje-cambio'),
                          ),
                        LiqButton.primary(
                          key: const ValueKey<String>('cambiar-contrasena'),
                          label: l10n.botonCambiarContrasena,
                          onPressed: estado.enProceso ? null : _cambiar,
                        ),
                        SizedBox(height: tokens.space.s32),
                        Semantics(
                          header: true,
                          child: Text(
                            l10n.seguridadCodigoTitulo.toUpperCase(),
                            style: tokens.text.caption,
                          ),
                        ),
                        SizedBox(height: tokens.space.s8),
                        Text(
                          l10n.seguridadCodigoMensaje,
                          style: tokens.text.bodySmall,
                        ),
                        SizedBox(height: tokens.space.s16),
                        Form(
                          key: _codigoKey,
                          child: LiqCampoContrasena(
                            key: const ValueKey<String>('contrasena-codigo'),
                            label: l10n.campoContrasenaActual,
                            controller: _contrasenaCodigo,
                            validator: _validarActual,
                            etiquetaMostrar: l10n.accionMostrarContrasena,
                            etiquetaOcultar: l10n.accionOcultarContrasena,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _generarCodigo(),
                          ),
                        ),
                        SizedBox(height: tokens.space.s8),
                        if (errorCodigo != null)
                          mensaje(
                            errorCodigo,
                            esError: true,
                            key: const ValueKey<String>('mensaje-codigo'),
                          ),
                        LiqButton.secondary(
                          key: const ValueKey<String>('nuevo-codigo'),
                          label: l10n.botonNuevoCodigo,
                          onPressed: estado.enProceso ? null : _generarCodigo,
                        ),
                        SizedBox(height: tokens.space.s32),
                        Semantics(
                          header: true,
                          child: Text(
                            l10n.seguridadRapidaTitulo.toUpperCase(),
                            style: tokens.text.caption,
                          ),
                        ),
                        SizedBox(height: tokens.space.s8),
                        Text(
                          rapidaActiva
                              ? l10n.seguridadRapidaActiva
                              : l10n.seguridadRapidaDescripcion,
                          key: const ValueKey<String>('texto-rapida'),
                          style: tokens.text.bodySmall,
                        ),
                        SizedBox(height: tokens.space.s16),
                        if (rapidaActiva)
                          LiqButton.secondary(
                            key: const ValueKey<String>('desactivar-rapida'),
                            label: l10n.botonDesactivarRapida,
                            onPressed: estado.enProceso
                                ? null
                                : () => ref
                                      .read(seguridadProvider.notifier)
                                      .desactivarEntradaRapida(),
                          )
                        else ...<Widget>[
                          Form(
                            key: _rapidaKey,
                            child: LiqCampoContrasena(
                              key: const ValueKey<String>('contrasena-rapida'),
                              label: l10n.campoContrasenaActual,
                              controller: _contrasenaRapida,
                              validator: _validarActual,
                              etiquetaMostrar: l10n.accionMostrarContrasena,
                              etiquetaOcultar: l10n.accionOcultarContrasena,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _activarRapida(),
                            ),
                          ),
                          SizedBox(height: tokens.space.s8),
                          if (errorRapida != null)
                            mensaje(
                              errorRapida,
                              esError: true,
                              key: const ValueKey<String>('mensaje-rapida'),
                            ),
                          LiqButton.secondary(
                            key: const ValueKey<String>('activar-rapida'),
                            label: l10n.botonActivarRapida,
                            onPressed: estado.enProceso ? null : _activarRapida,
                          ),
                        ],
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
