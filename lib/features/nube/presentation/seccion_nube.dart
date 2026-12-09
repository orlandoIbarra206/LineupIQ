import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/acceso.dart';
import '../../../core/errors/falla.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../juegos/presentation/etiquetas_juego.dart';
import 'cuenta_nube_view_model.dart';
import 'etiquetas_nube.dart';
import 'sincronizacion_view_model.dart';

/// La parte de Ajustes de la cuenta en la nube: el correo, cómo va la copia,
/// sincronizar y salir; o, si la cuenta es solo de este teléfono, conectarla.
class SeccionNube extends ConsumerStatefulWidget {
  const SeccionNube({super.key});

  @override
  ConsumerState<SeccionNube> createState() => _SeccionNubeState();
}

class _SeccionNubeState extends ConsumerState<SeccionNube> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _correo = TextEditingController();
  final TextEditingController _contrasena = TextEditingController();
  bool _conectando = false;

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _salir() async {
    final AppLocalizations l10n = context.l10n;
    final CuentaNubeViewModel acciones = ref.read(
      cuentaNubeAccionesProvider.notifier,
    );
    final bool confirmado = await mostrarDialogoConfirmacion(
      context,
      titulo: l10n.confirmarSalirCuentaTitulo,
      mensaje: l10n.confirmarSalirCuentaMensaje,
      etiquetaConfirmar: l10n.botonConfirmarSalirCuenta,
      etiquetaCancelar: l10n.botonCancelar,
    );
    if (confirmado) await acciones.salirDeLaCuenta();
  }

  Future<void> _conectar() async {
    if (!_formKey.currentState!.validate()) return;
    final bool ok = await ref
        .read(cuentaNubeAccionesProvider.notifier)
        .conectar(correo: _correo.text, contrasena: _contrasena.text);
    if (!mounted) return;
    _contrasena.clear();
    if (ok) setState(() => _conectando = false);
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final String? correo = ref.watch(correoVinculadoProvider).value;
    final CuentaNubeEstado acciones = ref.watch(cuentaNubeAccionesProvider);
    final EstadoSincronizacion copia = ref.watch(sincronizacionProvider);
    final DateTime ahora = ref.watch(relojProvider)();
    final Falla? falla = acciones.falla ?? copia.falla;
    // Solo con la sesión abierta (Ajustes no se ve sin ella).
    if (ref.watch(accesoProvider).value is! Abierta) {
      return const SizedBox.shrink();
    }

    final Widget? error = falla == null
        ? null
        : Padding(
            padding: EdgeInsets.only(top: tokens.space.s12),
            child: Semantics(
              liveRegion: true,
              child: Text(
                mensajeDeNube(l10n, falla, ahora),
                key: const ValueKey<String>('error-nube'),
                style: tokens.text.bodySmall.copyWith(
                  color: tokens.colors.dangerOnTint,
                ),
              ),
            ),
          );

    return LiqCard(
      key: const ValueKey<String>('ajustes-nube'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (correo != null) ...<Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.cloud_done, size: 22, color: tokens.colors.accent),
                SizedBox(width: tokens.space.s12),
                Expanded(child: Text(correo, style: tokens.text.bodyStrong)),
              ],
            ),
            SizedBox(height: tokens.space.s8),
            Text(
              copia.enProceso
                  ? l10n.nubeEstadoSubiendo
                  : copia.ultima != null
                  ? l10n.nubeEstadoAlDia(
                      formatearHora(context, copia.ultima!.toLocal()),
                    )
                  : l10n.nubeEstadoAutomatica,
              style: tokens.text.bodySmall,
            ),
            ?error,
            SizedBox(height: tokens.space.s16),
            LiqButton.secondary(
              key: const ValueKey<String>('sincronizar'),
              label: l10n.botonSincronizar,
              icon: Icons.sync,
              onPressed: copia.enProceso || acciones.enProceso
                  ? null
                  : () => ref.read(sincronizacionProvider.notifier).ahora(),
            ),
            SizedBox(height: tokens.space.s8),
            LiqButton.secondary(
              key: const ValueKey<String>('salir-cuenta'),
              label: acciones.enProceso
                  ? l10n.cuentaConectando
                  : l10n.botonSalirCuenta,
              icon: Icons.logout,
              onPressed: acciones.enProceso ? null : _salir,
            ),
          ] else ...<Widget>[
            Text(l10n.nubeSinConectar, style: tokens.text.bodySmall),
            if (_conectando)
              Padding(
                padding: EdgeInsets.only(top: tokens.space.s16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        l10n.conectarDescripcion,
                        style: tokens.text.bodySmall,
                      ),
                      SizedBox(height: tokens.space.s12),
                      LiqTextField(
                        key: const ValueKey<String>('correo-conectar'),
                        label: l10n.campoCorreo,
                        controller: _correo,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: (String? t) =>
                            esCorreo(t ?? '') ? null : l10n.errorCorreo,
                      ),
                      SizedBox(height: tokens.space.s8),
                      LiqCampoContrasena(
                        key: const ValueKey<String>('contrasena-conectar'),
                        label: l10n.campoContrasenaActual,
                        controller: _contrasena,
                        etiquetaMostrar: l10n.accionMostrarContrasena,
                        etiquetaOcultar: l10n.accionOcultarContrasena,
                        validator: (String? t) => (t ?? '').isEmpty
                            ? l10n.errorContrasenaVacia
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ?error,
            SizedBox(height: tokens.space.s16),
            LiqButton.primary(
              key: const ValueKey<String>('conectar-nube'),
              label: acciones.enProceso
                  ? l10n.cuentaConectando
                  : l10n.botonConectarNube,
              icon: Icons.cloud_upload_outlined,
              onPressed: acciones.enProceso
                  ? null
                  : _conectando
                  ? _conectar
                  : () => setState(() => _conectando = true),
            ),
          ],
        ],
      ),
    );
  }
}
