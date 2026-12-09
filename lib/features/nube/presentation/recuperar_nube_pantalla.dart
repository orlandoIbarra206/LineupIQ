import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/proveedores.dart';
import '../../../app/rutas.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import 'cuenta_nube_view_model.dart';
import 'etiquetas_nube.dart';

/// "Olvidé mi contraseña" de una cuenta en la nube: se manda un correo para
/// elegir una nueva y luego se vuelve a entrar, descargando los datos.
class RecuperarNubePantalla extends ConsumerWidget {
  const RecuperarNubePantalla({required this.correo, super.key});

  final String correo;

  Future<void> _entrarDeNuevo(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = context.l10n;
    final CuentaNubeViewModel acciones = ref.read(
      cuentaNubeAccionesProvider.notifier,
    );
    final bool confirmado = await mostrarDialogoConfirmacion(
      context,
      titulo: l10n.confirmarEntrarDeNuevoTitulo,
      mensaje: l10n.confirmarEntrarDeNuevoMensaje,
      etiquetaConfirmar: l10n.botonConfirmarEntrarDeNuevo,
      etiquetaCancelar: l10n.botonCancelar,
    );
    if (confirmado) await acciones.empezarDeNuevo();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final CuentaNubeEstado estado = ref.watch(cuentaNubeAccionesProvider);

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
                  titulo: l10n.botonOlvideContrasena,
                  etiquetaVolver: l10n.botonVolver,
                  onVolver: () => context.canPop()
                      ? context.pop()
                      : context.go(Rutas.bloqueo),
                ),
                SizedBox(height: tokens.space.s24),
                Padding(
                  padding: EdgeInsets.only(left: tokens.space.s8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        l10n.recuperarNubeDescripcion(correo),
                        style: tokens.text.body,
                      ),
                      SizedBox(height: tokens.space.s16),
                      LiqButton.primary(
                        key: const ValueKey<String>('enviar-correo'),
                        label: l10n.botonEnviarCorreo,
                        icon: Icons.mail_outline,
                        onPressed: estado.enProceso
                            ? null
                            : () => ref
                                  .read(cuentaNubeAccionesProvider.notifier)
                                  .enviarCorreo(correo),
                      ),
                      if (estado.correoEnviado) ...<Widget>[
                        SizedBox(height: tokens.space.s12),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            l10n.recuperarCorreoEnviado,
                            style: tokens.text.bodyStrong,
                          ),
                        ),
                      ],
                      if (estado.falla != null) ...<Widget>[
                        SizedBox(height: tokens.space.s12),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            mensajeDeNube(
                              l10n,
                              estado.falla!,
                              ref.watch(relojProvider)(),
                            ),
                            style: tokens.text.bodySmall.copyWith(
                              color: tokens.colors.dangerOnTint,
                            ),
                          ),
                        ),
                      ],
                      SizedBox(height: tokens.space.s24),
                      Text(
                        l10n.recuperarNubeDespues,
                        style: tokens.text.bodySmall,
                      ),
                      SizedBox(height: tokens.space.s12),
                      LiqButton.secondary(
                        key: const ValueKey<String>('entrar-de-nuevo'),
                        label: l10n.botonEntrarDeNuevo,
                        onPressed: estado.enProceso
                            ? null
                            : () => _entrarDeNuevo(context, ref),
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
