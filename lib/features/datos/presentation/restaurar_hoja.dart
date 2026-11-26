import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/respaldo.dart';
import '../../../core/errors/falla.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../juegos/presentation/etiquetas_juego.dart';
import 'restaurar_view_model.dart';

/// Abre la hoja para restaurar un respaldo: elegir el archivo, escribir la
/// contraseña (o el código de recuperación) que tenía la cuenta al hacerlo y
/// confirmar. Solo se ofrece en un teléfono sin cuenta.
Future<void> mostrarHojaRestaurar(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.liq.colors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.liq.radius.xl),
      ),
      side: BorderSide(color: context.liq.colors.border),
    ),
    builder: (BuildContext _) => const _HojaRestaurar(),
  );
}

class _HojaRestaurar extends ConsumerStatefulWidget {
  const _HojaRestaurar();

  @override
  ConsumerState<_HojaRestaurar> createState() => _HojaRestaurarState();
}

class _HojaRestaurarState extends ConsumerState<_HojaRestaurar> {
  final TextEditingController _secreto = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Empieza de cero aunque la hoja se haya abierto antes. Se difiere un
    // cuadro: no se puede cambiar un proveedor mientras se arma el árbol.
    Future<void>.microtask(() {
      if (mounted) ref.read(restaurarProvider.notifier).reiniciar();
    });
  }

  @override
  void dispose() {
    _secreto.dispose();
    super.dispose();
  }

  Future<void> _restaurar() async {
    // El notificador se toma antes de cerrar la hoja: al cerrarla este widget
    // deja de existir, pero lo que falta (volver a leer la cuenta y entrar)
    // sigue en el notificador.
    final RestaurarViewModel vm = ref.read(restaurarProvider.notifier);
    final String secreto = _secreto.text;
    final SecretoDeRespaldo? usado = await vm.restaurar(secreto);
    if (usado == null) {
      if (mounted) _secreto.clear();
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    await vm.terminar(secreto, usado);
  }

  String? _mensajeDe(AppLocalizations l10n, Falla? falla) => switch (falla) {
    null => null,
    FallaRespaldo(:final MotivoRespaldo motivo) => switch (motivo) {
      MotivoRespaldo.noEsRespaldo => l10n.errorRespaldoNoEs,
      MotivoRespaldo.danado => l10n.errorRespaldoDanado,
      MotivoRespaldo.deVersionNueva => l10n.errorRespaldoVersionNueva,
      MotivoRespaldo.yaHayCuenta => l10n.errorRespaldoYaHayCuenta,
      MotivoRespaldo.secretoIncorrecto => l10n.errorRespaldoSecreto,
    },
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final RestaurarEstado estado = ref.watch(restaurarProvider);
    final ResumenRespaldo? resumen = estado.resumen;
    final Falla? falla = estado.falla;
    // Un fallo que no es de los conocidos (el sistema no pudo abrir o escribir)
    // lleva un mensaje general según lo que se intentaba.
    final String? error =
        _mensajeDe(l10n, falla) ??
        (falla == null
            ? null
            : resumen == null
            ? l10n.errorRespaldoLeer
            : l10n.errorRespaldoRestaurar);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          tokens.space.s20,
          tokens.space.s20,
          tokens.space.s20,
          tokens.space.s16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: Text(l10n.restaurarTitulo, style: tokens.text.h1),
                    ),
                    SizedBox(height: tokens.space.s8),
                    Text(
                      l10n.restaurarDescripcion,
                      style: tokens.text.bodySmall,
                    ),
                    SizedBox(height: tokens.space.s16),
                    if (resumen != null) ...<Widget>[
                      Text(
                        l10n.restaurarResumen(
                          resumen.usuario,
                          l10n.juegoFechaHora(
                            formatearFecha(context, resumen.creadoEn.toLocal()),
                            formatearHora(context, resumen.creadoEn.toLocal()),
                          ),
                        ),
                        key: const ValueKey<String>('resumen-respaldo'),
                        style: tokens.text.bodyStrong,
                      ),
                      SizedBox(height: tokens.space.s12),
                      LiqCampoContrasena(
                        key: const ValueKey<String>('secreto-respaldo'),
                        label: l10n.campoSecretoRespaldo,
                        controller: _secreto,
                        ayuda: l10n.restaurarAyudaSecreto,
                        etiquetaMostrar: l10n.accionMostrarContrasena,
                        etiquetaOcultar: l10n.accionOcultarContrasena,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) =>
                            estado.enProceso ? null : _restaurar(),
                      ),
                      SizedBox(height: tokens.space.s12),
                    ],
                    if (error != null) ...<Widget>[
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          key: const ValueKey<String>('error-restaurar'),
                          style: tokens.text.bodySmall.copyWith(
                            color: tokens.colors.dangerOnTint,
                          ),
                        ),
                      ),
                      SizedBox(height: tokens.space.s12),
                    ],
                  ],
                ),
              ),
            ),
            if (resumen == null)
              LiqButton.primary(
                key: const ValueKey<String>('elegir-respaldo'),
                label: l10n.botonElegirRespaldo,
                icon: Icons.folder_open,
                onPressed: estado.enProceso
                    ? null
                    : () =>
                          ref.read(restaurarProvider.notifier).elegirArchivo(),
              )
            else ...<Widget>[
              LiqButton.primary(
                key: const ValueKey<String>('restaurar-respaldo'),
                label: estado.enProceso
                    ? l10n.restaurarEnProceso
                    : l10n.botonRestaurar,
                onPressed: estado.enProceso ? null : _restaurar,
              ),
              SizedBox(height: tokens.space.s8),
              LiqButton.secondary(
                key: const ValueKey<String>('elegir-otro-respaldo'),
                label: l10n.botonElegirOtroRespaldo,
                onPressed: estado.enProceso
                    ? null
                    : () {
                        _secreto.clear();
                        ref.read(restaurarProvider.notifier).elegirArchivo();
                      },
              ),
            ],
            SizedBox(height: tokens.space.s8),
            LiqButton.secondary(
              key: const ValueKey<String>('cancelar-restaurar'),
              label: l10n.botonCancelar,
              onPressed: estado.enProceso
                  ? null
                  : () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
