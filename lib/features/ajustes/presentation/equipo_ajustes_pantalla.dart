import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../equipo/domain/validacion_equipo.dart';
import 'guardar_equipo_view_model.dart';

/// Editar el nombre y la modalidad por defecto del equipo (desde Ajustes).
class EquipoAjustesPantalla extends ConsumerWidget {
  const EquipoAjustesPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Equipo? equipo = ref.watch(equipoActivoProvider).value;
    if (equipo == null) return const Scaffold(body: SizedBox.shrink());
    return _Formulario(inicial: equipo);
  }
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario({required this.inicial});

  final Equipo inicial;

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  static const List<TipoJuego> _modalidades = <TipoJuego>[
    TipoJuego.fastpitch,
    TipoJuego.slowpitch,
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final FocusNode _nombreFocus = FocusNode();
  late final TextEditingController _nombre = TextEditingController(
    text: widget.inicial.nombre,
  );
  late TipoJuego _modalidad = widget.inicial.tipoJuego;

  AutovalidateMode _autovalidar = AutovalidateMode.disabled;

  @override
  void dispose() {
    _nombreFocus.dispose();
    _nombre.dispose();
    super.dispose();
  }

  String? _validarNombre(String? texto) {
    final AppLocalizations l10n = context.l10n;
    return switch (ValidacionEquipo.nombre(texto)) {
      ErrorNombreEquipo.vacio => l10n.errorNombreEquipoVacio,
      ErrorNombreEquipo.largo => l10n.errorNombreEquipoLargo,
      null => null,
    };
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidar = AutovalidateMode.onUserInteraction);
      _nombreFocus.requestFocus();
      return;
    }
    final bool ok = await ref
        .read(guardarEquipoProvider.notifier)
        .guardar(
          equipoId: widget.inicial.id,
          nombre: _nombre.text,
          tipoJuego: _modalidad,
        );
    if (ok && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final GuardarEquipoEstado estado = ref.watch(guardarEquipoProvider);
    final bool enProceso = estado is GuardarEquipoEnProceso;
    final bool conError = estado is GuardarEquipoConError;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: <Widget>[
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
                          titulo: l10n.tituloEditarEquipo,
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
                                  key: const ValueKey<String>('nombre-equipo'),
                                  label: l10n.campoNombreEquipo,
                                  controller: _nombre,
                                  focusNode: _nombreFocus,
                                  validator: _validarNombre,
                                  autovalidateMode: _autovalidar,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _guardar(),
                                ),
                                SizedBox(height: tokens.space.s16),
                                Semantics(
                                  header: true,
                                  child: Text(
                                    l10n.campoModalidad.toUpperCase(),
                                    style: tokens.text.caption,
                                  ),
                                ),
                                SizedBox(height: tokens.space.s8),
                                LiqSegmentedControl(
                                  options: <String>[
                                    l10n.modalidadFastpitch,
                                    l10n.modalidadSlowpitch,
                                  ],
                                  selectedIndex: _modalidades.indexOf(
                                    _modalidad,
                                  ),
                                  onChanged: (int i) => setState(
                                    () => _modalidad = _modalidades[i],
                                  ),
                                ),
                                SizedBox(height: tokens.space.s8),
                                Text(
                                  l10n.ajustesAyudaModalidad,
                                  style: tokens.text.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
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
                      if (conError) ...<Widget>[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            l10n.errorGuardarEquipo,
                            style: tokens.text.bodySmall.copyWith(
                              color: tokens.colors.dangerOnTint,
                            ),
                          ),
                        ),
                        SizedBox(height: tokens.space.s8),
                      ],
                      LiqButton.primary(
                        key: const ValueKey<String>('guardar-equipo'),
                        label: l10n.botonGuardarEquipo,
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
