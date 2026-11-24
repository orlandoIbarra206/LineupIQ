import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import 'crear_equipo_view_model.dart';

/// Primer uso: crear el equipo. Sin datos de ejemplo.
class BienvenidaPantalla extends ConsumerStatefulWidget {
  const BienvenidaPantalla({super.key});

  @override
  ConsumerState<BienvenidaPantalla> createState() => _BienvenidaPantallaState();
}

class _BienvenidaPantallaState extends ConsumerState<BienvenidaPantalla> {
  final TextEditingController _nombre = TextEditingController();
  TipoJuego _modalidad = TipoJuego.slowpitch;

  static const List<TipoJuego> _modalidades = <TipoJuego>[
    TipoJuego.fastpitch,
    TipoJuego.slowpitch,
  ];

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  void _crear() {
    ref
        .read(crearEquipoProvider.notifier)
        .crear(nombre: _nombre.text, tipoJuego: _modalidad);
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final CrearEquipoEstado estado = ref.watch(crearEquipoProvider);
    final bool guardando = estado is CrearEquipoGuardando;

    final String? errorNombre = switch (estado) {
      CrearEquipoConError(nombre: ErrorNombreEquipo.vacio) =>
        context.l10n.errorNombreEquipoVacio,
      CrearEquipoConError(nombre: ErrorNombreEquipo.largo) =>
        context.l10n.errorNombreEquipoLargo,
      _ => null,
    };
    final bool errorAlGuardar =
        estado is CrearEquipoConError && estado.alGuardar;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                tokens.space.s20,
                tokens.space.s40,
                tokens.space.s20,
                tokens.space.s24,
              ),
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text(
                    context.l10n.bienvenidaTitulo,
                    style: tokens.text.h1,
                  ),
                ),
                SizedBox(height: tokens.space.s8),
                Text(
                  context.l10n.bienvenidaSubtitulo,
                  style: tokens.text.body.copyWith(
                    color: tokens.colors.textMuted,
                  ),
                ),
                SizedBox(height: tokens.space.s32),
                LiqTextField(
                  label: context.l10n.campoNombreEquipo,
                  controller: _nombre,
                  forceErrorText: errorNombre,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _crear(),
                  autofocus: true,
                ),
                SizedBox(height: tokens.space.s24),
                Text(
                  context.l10n.campoModalidad.toUpperCase(),
                  style: tokens.text.caption,
                ),
                SizedBox(height: tokens.space.s8),
                LiqSegmentedControl(
                  options: <String>[
                    context.l10n.modalidadFastpitch,
                    context.l10n.modalidadSlowpitch,
                  ],
                  selectedIndex: _modalidades.indexOf(_modalidad),
                  onChanged: (int i) =>
                      setState(() => _modalidad = _modalidades[i]),
                ),
                SizedBox(height: tokens.space.s32),
                if (errorAlGuardar) ...<Widget>[
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      context.l10n.errorGuardarEquipo,
                      style: tokens.text.bodySmall.copyWith(
                        color: tokens.colors.dangerOnTint,
                      ),
                    ),
                  ),
                  SizedBox(height: tokens.space.s12),
                ],
                LiqButton.primary(
                  label: context.l10n.botonCrearEquipo,
                  onPressed: guardando ? null : _crear,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
