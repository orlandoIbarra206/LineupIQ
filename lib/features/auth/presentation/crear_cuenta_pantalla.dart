import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/acceso.dart';
import '../../../core/domain/nombre_usuario.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../datos/presentation/restaurar_hoja.dart';
import '../../equipo/domain/validacion_equipo.dart';
import 'aviso_modo_local.dart';
import 'crear_cuenta_view_model.dart';
import 'etiquetas_acceso.dart';

/// Primer uso: crear la cuenta y el equipo con solo tres datos (nombre de
/// usuario, contraseña y nombre del equipo). Sin datos de ejemplo.
///
/// Pide solo lo que falta: quien ya tenía equipo de una versión sin contraseña
/// solo crea su cuenta, y quien tiene cuenta pero no equipo solo crea el equipo.
class CrearCuentaPantalla extends ConsumerStatefulWidget {
  const CrearCuentaPantalla({super.key});

  @override
  ConsumerState<CrearCuentaPantalla> createState() =>
      _CrearCuentaPantallaState();
}

class _CrearCuentaPantallaState extends ConsumerState<CrearCuentaPantalla> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final FocusNode _usuarioFocus = FocusNode();
  final FocusNode _contrasenaFocus = FocusNode();
  final FocusNode _equipoFocus = FocusNode();
  final TextEditingController _usuario = TextEditingController();
  final TextEditingController _contrasena = TextEditingController();
  final TextEditingController _equipo = TextEditingController();

  /// Los errores aparecen al primer intento y desde entonces se actualizan
  /// mientras la persona corrige.
  AutovalidateMode _autovalidar = AutovalidateMode.disabled;

  @override
  void dispose() {
    _usuarioFocus.dispose();
    _contrasenaFocus.dispose();
    _equipoFocus.dispose();
    _usuario.dispose();
    _contrasena.dispose();
    _equipo.dispose();
    super.dispose();
  }

  String? _validarUsuario(String? texto) {
    final AppLocalizations l10n = context.l10n;
    return switch (NombreUsuario.validar(texto)) {
      ErrorNombreUsuario.vacio => l10n.errorUsuarioVacio,
      ErrorNombreUsuario.largo => l10n.errorUsuarioLargo,
      null => null,
    };
  }

  String? _validarContrasena(String? texto) =>
      mensajeDeContrasena(context.l10n, ReglasContrasena.validar(texto));

  String? _validarEquipo(String? texto) {
    final AppLocalizations l10n = context.l10n;
    return switch (ValidacionEquipo.nombre(texto)) {
      ErrorNombreEquipo.vacio => l10n.errorNombreEquipoVacio,
      ErrorNombreEquipo.largo => l10n.errorNombreEquipoLargo,
      null => null,
    };
  }

  void _crear({required bool pideCuenta, required bool pideEquipo}) {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidar = AutovalidateMode.onUserInteraction);
      // Primer campo inválido en orden visual.
      if (pideCuenta && NombreUsuario.validar(_usuario.text) != null) {
        _usuarioFocus.requestFocus();
      } else if (pideCuenta &&
          ReglasContrasena.validar(_contrasena.text) != null) {
        _contrasenaFocus.requestFocus();
      } else {
        _equipoFocus.requestFocus();
      }
      return;
    }
    ref
        .read(crearCuentaProvider.notifier)
        .crear(
          usuario: _usuario.text,
          contrasena: _contrasena.text,
          equipo: _equipo.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final CrearCuentaEstado estado = ref.watch(crearCuentaProvider);
    final bool enProceso = estado is CrearCuentaEnProceso;
    final bool errorAlGuardar = estado is CrearCuentaConError;
    final bool pideCuenta = ref.watch(accesoProvider).value is SinCuenta;
    final bool pideEquipo = ref.watch(equipoActivoProvider).value == null;

    final (String titulo, String subtitulo, String boton) = switch ((
      pideCuenta,
      pideEquipo,
    )) {
      (true, false) => (
        l10n.cuentaTituloSoloCuenta,
        l10n.cuentaSubtituloSoloCuenta,
        l10n.botonCrearSoloCuenta,
      ),
      (false, _) => (
        l10n.cuentaTituloSoloEquipo,
        l10n.cuentaSubtituloSoloEquipo,
        l10n.botonCrearSoloEquipo,
      ),
      _ => (l10n.cuentaTitulo, l10n.cuentaSubtitulo, l10n.botonCrearCuenta),
    };

    void enviar() => _crear(pideCuenta: pideCuenta, pideEquipo: pideEquipo);

    return Scaffold(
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
                        tokens.space.s20,
                        tokens.space.s40,
                        tokens.space.s20,
                        tokens.space.s16,
                      ),
                      children: <Widget>[
                        Text(
                          l10n.appNombre,
                          style: tokens.text.h2.copyWith(
                            color: tokens.colors.accent,
                          ),
                        ),
                        SizedBox(height: tokens.space.s16),
                        Semantics(
                          header: true,
                          child: Text(titulo, style: tokens.text.h1),
                        ),
                        SizedBox(height: tokens.space.s8),
                        Text(
                          subtitulo,
                          style: tokens.text.body.copyWith(
                            color: tokens.colors.textMuted,
                          ),
                        ),
                        if (pideCuenta) ...<Widget>[
                          SizedBox(height: tokens.space.s24),
                          const AvisoModoLocal(),
                        ],
                        SizedBox(height: tokens.space.s24),
                        Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              if (pideCuenta) ...<Widget>[
                                LiqTextField(
                                  key: const ValueKey<String>('usuario-cuenta'),
                                  label: l10n.campoUsuario,
                                  controller: _usuario,
                                  focusNode: _usuarioFocus,
                                  validator: _validarUsuario,
                                  autovalidateMode: _autovalidar,
                                  keyboardType: TextInputType.name,
                                  textCapitalization: TextCapitalization.words,
                                  // Un poco más que el máximo para que quien pega un
                                  // texto larguísimo vea el error "largo" en vez de
                                  // que se le corte en silencio.
                                  inputFormatters: <TextInputFormatter>[
                                    LengthLimitingTextInputFormatter(
                                      NombreUsuario.largoMaximo + 20,
                                    ),
                                  ],
                                  textInputAction: TextInputAction.next,
                                ),
                                SizedBox(height: tokens.space.s8),
                                LiqCampoContrasena(
                                  key: const ValueKey<String>(
                                    'contrasena-cuenta',
                                  ),
                                  label: l10n.campoContrasena,
                                  controller: _contrasena,
                                  focusNode: _contrasenaFocus,
                                  validator: _validarContrasena,
                                  autovalidateMode: _autovalidar,
                                  ayuda: l10n.cuentaAyudaContrasena,
                                  etiquetaMostrar: l10n.accionMostrarContrasena,
                                  etiquetaOcultar: l10n.accionOcultarContrasena,
                                  textInputAction: pideEquipo
                                      ? TextInputAction.next
                                      : TextInputAction.done,
                                  onFieldSubmitted: pideEquipo
                                      ? null
                                      : (_) => enviar(),
                                ),
                              ],
                              if (pideEquipo) ...<Widget>[
                                if (pideCuenta)
                                  SizedBox(height: tokens.space.s8),
                                LiqTextField(
                                  key: const ValueKey<String>('equipo-cuenta'),
                                  label: l10n.campoNombreEquipo,
                                  controller: _equipo,
                                  focusNode: _equipoFocus,
                                  validator: _validarEquipo,
                                  autovalidateMode: _autovalidar,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => enviar(),
                                ),
                              ],
                            ],
                          ),
                        ),
                        // Solo en una instalación nueva (sin cuenta ni equipo):
                        // restaurar reemplaza todo lo que haya en el teléfono.
                        if (pideCuenta && pideEquipo) ...<Widget>[
                          SizedBox(height: tokens.space.s24),
                          Text(
                            l10n.bienvenidaRespaldoPregunta,
                            style: tokens.text.bodySmall,
                          ),
                          SizedBox(height: tokens.space.s8),
                          LiqButton.secondary(
                            key: const ValueKey<String>(
                              'restaurar-respaldo-inicio',
                            ),
                            label: l10n.botonRestaurarRespaldo,
                            icon: Icons.restore,
                            onPressed: enProceso
                                ? null
                                : () => mostrarHojaRestaurar(context),
                          ),
                        ],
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
                        if (errorAlGuardar) ...<Widget>[
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              l10n.errorCrearCuenta,
                              style: tokens.text.bodySmall.copyWith(
                                color: tokens.colors.dangerOnTint,
                              ),
                            ),
                          ),
                          SizedBox(height: tokens.space.s8),
                        ],
                        LiqButton.primary(
                          key: const ValueKey<String>('crear-cuenta'),
                          label: boton,
                          onPressed: enProceso ? null : enviar,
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
