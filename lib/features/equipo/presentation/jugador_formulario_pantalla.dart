import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/proveedores.dart';
import '../../../app/rutas.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/domain/reglas_modalidad.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../domain/validacion_jugador.dart';
import 'etiquetas_equipo.dart';
import 'guardar_jugador_view_model.dart';
import 'jugadores_providers.dart';

/// Alta o edición de un jugador. Sin [jugadorId] crea uno nuevo.
class JugadorFormularioPantalla extends ConsumerWidget {
  const JugadorFormularioPantalla({super.key, this.jugadorId});

  final String? jugadorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? id = jugadorId;
    if (id == null) return const _Formulario();

    return switch (ref.watch(jugadorPorIdProvider(id))) {
      AsyncData(value: final Jugador jugador) => _Formulario(inicial: jugador),
      AsyncError() => Scaffold(
        body: SafeArea(
          child: LiqEmptyState(
            icon: Icons.person_off_outlined,
            title: context.l10n.errorJugadorNoEncontradoTitulo,
            message: context.l10n.errorJugadorNoEncontrado,
            action: LiqButton.secondary(
              label: context.l10n.botonVolver,
              expanded: false,
              onPressed: () => context.pop(),
            ),
          ),
        ),
      ),
      _ => const Scaffold(body: SizedBox.shrink()),
    };
  }
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario({this.inicial});

  final Jugador? inicial;

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final FocusNode _nombreFocus = FocusNode();
  final FocusNode _numeroFocus = FocusNode();
  late final TextEditingController _nombre = TextEditingController(
    text: widget.inicial?.nombre ?? '',
  );
  late final TextEditingController _numero = TextEditingController(
    text: widget.inicial?.numero?.toString() ?? '',
  );
  late Posicion? _posicion = widget.inicial?.posicion;

  /// Las posiciones que ofrece la liga (sin bateador designado). Si el jugador
  /// ya tiene una que la liga no usa, se conserva para no perderla al editar.
  List<Posicion> get _posiciones {
    final TipoJuego tipo =
        ref.watch(equipoActivoProvider).value?.tipoJuego ?? TipoJuego.slowpitch;
    final List<Posicion> base = ReglasModalidad.de(tipo).posiciones;
    final Posicion? actual = _posicion;
    return actual == null || base.contains(actual)
        ? base
        : <Posicion>[...base, actual];
  }

  /// Los errores aparecen al primer intento de guardar, y desde entonces se
  /// actualizan mientras la persona corrige.
  AutovalidateMode _autovalidar = AutovalidateMode.disabled;

  bool get _esEdicion => widget.inicial != null;

  @override
  void dispose() {
    _nombreFocus.dispose();
    _numeroFocus.dispose();
    _nombre.dispose();
    _numero.dispose();
    super.dispose();
  }

  String? _validarNombre(String? texto) {
    final AppLocalizations l10n = context.l10n;
    return switch (ValidacionJugador.nombre(texto)) {
      ErrorNombreJugador.vacio => l10n.errorNombreJugadorVacio,
      ErrorNombreJugador.largo => l10n.errorNombreJugadorLargo,
      null => null,
    };
  }

  String? _validarNumero(String? texto) => ValidacionJugador.numeroValido(texto)
      ? null
      : context.l10n.errorNumeroJugador;

  String? _validarPosicion(Posicion? posicion) =>
      posicion == null ? context.l10n.errorPosicionJugador : null;

  Future<void> _guardar() async {
    final Set<FormFieldState<Object?>> invalidos = _formKey.currentState!
        .validateGranularly();
    if (invalidos.isNotEmpty) {
      setState(() => _autovalidar = AutovalidateMode.onUserInteraction);
      // Primer campo inválido en orden visual (un Set no tiene orden).
      if (ValidacionJugador.nombre(_nombre.text) != null) {
        _nombreFocus.requestFocus();
      } else if (!ValidacionJugador.numeroValido(_numero.text)) {
        _numeroFocus.requestFocus();
      }
      return;
    }
    final bool ok = await ref
        .read(guardarJugadorProvider.notifier)
        .guardar(
          jugadorId: widget.inicial?.id,
          nombre: _nombre.text,
          numeroTexto: _numero.text,
          posicion: _posicion!,
        );
    if (ok && mounted) context.pop();
  }

  Future<void> _eliminar() async {
    final Jugador jugador = widget.inicial!;
    final AppLocalizations l10n = context.l10n;
    final bool confirmado = await mostrarDialogoConfirmacion(
      context,
      titulo: l10n.confirmarEliminarJugadorTitulo(jugador.nombre),
      mensaje: l10n.confirmarEliminarJugadorMensaje,
      etiquetaConfirmar: l10n.botonEliminar,
      etiquetaCancelar: l10n.botonCancelar,
      peligro: true,
    );
    if (!confirmado || !mounted) return;
    final bool ok = await ref
        .read(guardarJugadorProvider.notifier)
        .eliminar(jugador.id);
    // Sin el jugador no hay perfil al cual volver: se regresa a la plantilla.
    if (ok && mounted) context.go(Rutas.equipo);
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final GuardarJugadorEstado estado = ref.watch(guardarJugadorProvider);
    final bool enProceso = estado is GuardarJugadorEnProceso;

    final String? errorAccion = switch (estado) {
      GuardarJugadorConError(alEliminar: true) => l10n.errorEliminarJugador,
      GuardarJugadorConError() => l10n.errorGuardarJugador,
      _ => null,
    };

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: <Widget>[
                // Campos: se desplazan. El botón de guardar queda fijo abajo,
                // siempre a la vista y encima del teclado.
                Expanded(
                  child: FocusTraversalGroup(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        tokens.space.s12,
                        tokens.space.s12,
                        tokens.space.s20,
                        tokens.space.s16,
                      ),
                      children: <Widget>[
                        LiqEncabezadoAtras(
                          titulo: _esEdicion
                              ? l10n.tituloEditarJugador
                              : l10n.tituloNuevoJugador,
                          etiquetaVolver: l10n.botonVolver,
                          onVolver: () => context.pop(),
                        ),
                        SizedBox(height: tokens.space.s24),
                        Padding(
                          padding: EdgeInsets.only(left: tokens.space.s8),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                LiqTextField(
                                  key: const ValueKey<String>('nombre-jugador'),
                                  label: l10n.campoNombreJugador,
                                  controller: _nombre,
                                  focusNode: _nombreFocus,
                                  validator: _validarNombre,
                                  autovalidateMode: _autovalidar,
                                  keyboardType: TextInputType.name,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                  autofocus: !_esEdicion,
                                ),
                                SizedBox(height: tokens.space.s8),
                                LiqTextField(
                                  key: const ValueKey<String>('numero-jugador'),
                                  label: l10n.campoNumeroJugador,
                                  controller: _numero,
                                  focusNode: _numeroFocus,
                                  validator: _validarNumero,
                                  autovalidateMode: _autovalidar,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: <TextInputFormatter>[
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(3),
                                  ],
                                  textInputAction: TextInputAction.done,
                                ),
                                SizedBox(height: tokens.space.s16),
                                LiqSelectorOpciones<Posicion>(
                                  key: const ValueKey<String>(
                                    'posicion-jugador',
                                  ),
                                  etiqueta: l10n.campoPosicionJugador,
                                  initialValue: _posicion,
                                  validator: _validarPosicion,
                                  autovalidateMode: _autovalidar,
                                  onChanged: (Posicion p) => _posicion = p,
                                  opciones: <LiqOpcion<Posicion>>[
                                    for (final Posicion p in _posiciones)
                                      LiqOpcion<Posicion>(
                                        valor: p,
                                        etiqueta: l10n.etiquetaPosicion(p),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_esEdicion) ...<Widget>[
                          SizedBox(height: tokens.space.s24),
                          Padding(
                            padding: EdgeInsets.only(left: tokens.space.s8),
                            child: LiqButton.danger(
                              key: const ValueKey<String>('eliminar-jugador'),
                              label: l10n.botonEliminarJugador,
                              icon: Icons.delete_outline,
                              onPressed: enProceso ? null : _eliminar,
                            ),
                          ),
                        ],
                      ],
                    ),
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
                      if (errorAccion != null) ...<Widget>[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            errorAccion,
                            style: tokens.text.bodySmall.copyWith(
                              color: tokens.colors.dangerOnTint,
                            ),
                          ),
                        ),
                        SizedBox(height: tokens.space.s8),
                      ],
                      LiqButton.primary(
                        key: const ValueKey<String>('guardar-jugador'),
                        label: l10n.botonGuardarJugador,
                        onPressed: enProceso ? null : _guardar,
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
