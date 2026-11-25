import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/proveedores.dart';
import '../../../app/rutas.dart';
import '../../../core/domain/acceso.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import 'etiquetas_acceso.dart';
import 'recuperar_view_model.dart';

/// "Olvidé mi contraseña": con el código de recuperación se elige una contraseña
/// nueva sin perder los datos. Cada intento con un código incorrecto cuenta,
/// igual que con la contraseña.
class RecuperarPantalla extends ConsumerStatefulWidget {
  const RecuperarPantalla({super.key});

  @override
  ConsumerState<RecuperarPantalla> createState() => _RecuperarPantallaState();
}

class _RecuperarPantallaState extends ConsumerState<RecuperarPantalla> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final FocusNode _codigoFocus = FocusNode();
  final FocusNode _contrasenaFocus = FocusNode();
  final TextEditingController _codigo = TextEditingController();
  final TextEditingController _contrasena = TextEditingController();

  AutovalidateMode _autovalidar = AutovalidateMode.disabled;

  @override
  void dispose() {
    _codigoFocus.dispose();
    _contrasenaFocus.dispose();
    _codigo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  String? _validarCodigo(String? texto) =>
      CodigoRecuperacion.tieneForma(texto ?? '')
      ? null
      : context.l10n.errorCodigoForma;

  String? _validarContrasena(String? texto) =>
      mensajeDeContrasena(context.l10n, ReglasContrasena.validar(texto));

  void _restablecer() {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidar = AutovalidateMode.onUserInteraction);
      if (!CodigoRecuperacion.tieneForma(_codigo.text)) {
        _codigoFocus.requestFocus();
      } else {
        _contrasenaFocus.requestFocus();
      }
      return;
    }
    ref
        .read(recuperarProvider.notifier)
        .restablecer(codigo: _codigo.text, nueva: _contrasena.text);
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final RecuperarEstado estado = ref.watch(recuperarProvider);
    final DateTime ahora = ref.watch(relojProvider)();
    final bool enProceso = estado is RecuperarEnProceso;

    ref.listen<RecuperarEstado>(recuperarProvider, (_, RecuperarEstado nuevo) {
      // Un código que no sirvió no se deja escrito.
      if (nuevo is RecuperarConError) _codigo.clear();
    });

    final String? mensaje = estado is RecuperarConError
        ? mensajeDeAcceso(l10n, estado.falla, ahora, esCodigo: true) ??
              l10n.errorRecuperar
        : null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool volvio, _) {
        if (!volvio) context.go(Rutas.bloqueo);
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              // Campos: se desplazan. El botón queda fijo abajo, siempre a la
              // vista y encima del teclado.
              child: FocusTraversalGroup(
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
                            titulo: l10n.recuperarTitulo,
                            etiquetaVolver: l10n.botonVolver,
                            onVolver: () => context.go(Rutas.bloqueo),
                          ),
                          SizedBox(height: tokens.space.s16),
                          Padding(
                            padding: EdgeInsets.only(left: tokens.space.s8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Text(
                                  l10n.recuperarSubtitulo,
                                  style: tokens.text.body.copyWith(
                                    color: tokens.colors.textMuted,
                                  ),
                                ),
                                SizedBox(height: tokens.space.s24),
                                Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      LiqTextField(
                                        key: const ValueKey<String>(
                                          'codigo-recuperar',
                                        ),
                                        label: l10n.campoCodigo,
                                        controller: _codigo,
                                        focusNode: _codigoFocus,
                                        validator: _validarCodigo,
                                        autovalidateMode: _autovalidar,
                                        ayuda: l10n.ayudaCodigo,
                                        autocorrect: false,
                                        enableSuggestions: false,
                                        textCapitalization:
                                            TextCapitalization.characters,
                                        inputFormatters: <TextInputFormatter>[
                                          LengthLimitingTextInputFormatter(
                                            CodigoRecuperacion.largo + 8,
                                          ),
                                        ],
                                        textInputAction: TextInputAction.next,
                                      ),
                                      SizedBox(height: tokens.space.s8),
                                      LiqCampoContrasena(
                                        key: const ValueKey<String>(
                                          'contrasena-recuperar',
                                        ),
                                        label: l10n.campoContrasenaNueva,
                                        controller: _contrasena,
                                        focusNode: _contrasenaFocus,
                                        validator: _validarContrasena,
                                        autovalidateMode: _autovalidar,
                                        ayuda: l10n.cuentaAyudaContrasena,
                                        etiquetaMostrar:
                                            l10n.accionMostrarContrasena,
                                        etiquetaOcultar:
                                            l10n.accionOcultarContrasena,
                                        textInputAction: TextInputAction.done,
                                        onFieldSubmitted: (_) => _restablecer(),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: tokens.space.s8),
                                if (mensaje != null)
                                  Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      mensaje,
                                      key: const ValueKey<String>(
                                        'mensaje-recuperar',
                                      ),
                                      style: tokens.text.bodySmall.copyWith(
                                        color: tokens.colors.dangerOnTint,
                                      ),
                                    ),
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
                      child: LiqButton.primary(
                        key: const ValueKey<String>('restablecer'),
                        label: l10n.botonRestablecer,
                        onPressed: enProceso ? null : _restablecer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
