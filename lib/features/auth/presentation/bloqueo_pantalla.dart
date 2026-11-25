import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/proveedores.dart';
import '../../../app/rutas.dart';
import '../../../core/domain/acceso.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import 'entrar_view_model.dart';
import 'etiquetas_acceso.dart';

/// La app está bloqueada: pide la contraseña. Se llega al abrir la app, al
/// cerrar la sesión y al volver después del bloqueo automático. Tras varios
/// fallos seguidos hace esperar (con cuenta regresiva) antes de dejar probar
/// otra vez; la espera se guarda, así que reiniciar la app no la salta.
class BloqueoPantalla extends ConsumerStatefulWidget {
  const BloqueoPantalla({super.key});

  @override
  ConsumerState<BloqueoPantalla> createState() => _BloqueoPantallaState();
}

class _BloqueoPantallaState extends ConsumerState<BloqueoPantalla> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _contrasena = TextEditingController();
  final FocusNode _contrasenaFocus = FocusNode();

  /// Solo corre mientras hay una espera: con la cuenta regresiva, la pantalla
  /// se redibuja cada segundo; sin ella no hay nada que actualizar.
  Timer? _reloj;

  @override
  void dispose() {
    _reloj?.cancel();
    _contrasena.dispose();
    _contrasenaFocus.dispose();
    super.dispose();
  }

  void _sincronizarReloj({required bool enEspera}) {
    if (enEspera && _reloj == null) {
      _reloj = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!enEspera && _reloj != null) {
      _reloj!.cancel();
      _reloj = null;
    }
  }

  String? _validarContrasena(String? texto) =>
      (texto ?? '').isEmpty ? context.l10n.errorContrasenaVacia : null;

  void _entrar() {
    if (!_formKey.currentState!.validate()) {
      _contrasenaFocus.requestFocus();
      return;
    }
    ref.read(entrarProvider.notifier).entrar(_contrasena.text);
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final EstadoAcceso? acceso = ref.watch(accesoProvider).value;
    final EntrarEstado estado = ref.watch(entrarProvider);
    final DateTime ahora = ref.watch(relojProvider)();

    // Después de equivocarse se borra lo escrito (nadie ve ni reutiliza un
    // intento fallido) y el cursor vuelve al campo: el "Enter" del teclado lo
    // había cerrado y así se puede probar otra vez de inmediato.
    ref.listen<EntrarEstado>(entrarProvider, (_, EntrarEstado nuevo) {
      if (nuevo is EntrarConError) {
        _contrasena.clear();
        _contrasenaFocus.requestFocus();
      }
    });

    final String usuario = acceso is Bloqueada ? acceso.usuario : '';
    final DateTime? espera = acceso is Bloqueada ? acceso.esperaHasta : null;
    final bool enEspera = espera != null && espera.isAfter(ahora);
    final bool enProceso = estado is EntrarEnProceso;
    _sincronizarReloj(enEspera: enEspera);

    final bool entradaRapida = acceso is Bloqueada && acceso.entradaRapida;

    final String? mensaje = enEspera
        ? l10n.errorEsperar(formatoEspera(espera.difference(ahora)))
        : estado is EntrarConError && estado.porDispositivo
        ? l10n.errorEntradaRapida
        : estado is EntrarConError
        ? mensajeDeAcceso(l10n, estado.falla, ahora) ?? l10n.errorIniciarSesion
        : null;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            // Contraseña: se desplaza. Los botones quedan fijos abajo, siempre a
            // la vista y encima del teclado.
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
                          child: Text(
                            l10n.bloqueoTitulo(usuario),
                            style: tokens.text.h1,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(height: tokens.space.s8),
                        Text(
                          l10n.bloqueoSubtitulo,
                          style: tokens.text.body.copyWith(
                            color: tokens.colors.textMuted,
                          ),
                        ),
                        SizedBox(height: tokens.space.s32),
                        Form(
                          key: _formKey,
                          child: LiqCampoContrasena(
                            key: const ValueKey<String>('contrasena-bloqueo'),
                            label: l10n.campoContrasena,
                            controller: _contrasena,
                            focusNode: _contrasenaFocus,
                            validator: _validarContrasena,
                            etiquetaMostrar: l10n.accionMostrarContrasena,
                            etiquetaOcultar: l10n.accionOcultarContrasena,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _entrar(),
                            autofocus: true,
                          ),
                        ),
                        SizedBox(height: tokens.space.s8),
                        if (mensaje != null)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              mensaje,
                              key: const ValueKey<String>('mensaje-bloqueo'),
                              style: tokens.text.bodySmall.copyWith(
                                color: tokens.colors.dangerOnTint,
                              ),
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
                        LiqButton.primary(
                          key: const ValueKey<String>('entrar'),
                          label: l10n.botonEntrar,
                          onPressed: enProceso || enEspera ? null : _entrar,
                        ),
                        if (entradaRapida) ...<Widget>[
                          SizedBox(height: tokens.space.s12),
                          LiqButton.secondary(
                            key: const ValueKey<String>('entrar-con-pin'),
                            label: l10n.botonEntrarConPin,
                            icon: Icons.fingerprint,
                            onPressed: enProceso
                                ? null
                                : () => ref
                                      .read(entrarProvider.notifier)
                                      .entrarConDispositivo(),
                          ),
                        ],
                        SizedBox(height: tokens.space.s12),
                        LiqButton.secondary(
                          key: const ValueKey<String>('olvide-contrasena'),
                          label: l10n.botonOlvideContrasena,
                          onPressed: () => context.go(Rutas.recuperar),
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
