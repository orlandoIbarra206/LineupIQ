import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import 'etiquetas_acceso.dart';

/// Muestra el código de recuperación **una sola vez**. No se puede salir sin
/// confirmar que se guardó: es la única forma de volver a entrar si se olvida
/// la contraseña, y después de esta pantalla ya no existe en claro en ninguna
/// parte (en la base solo queda su huella).
class CodigoRecuperacionPantalla extends ConsumerStatefulWidget {
  const CodigoRecuperacionPantalla({super.key});

  @override
  ConsumerState<CodigoRecuperacionPantalla> createState() =>
      _CodigoRecuperacionPantallaState();
}

class _CodigoRecuperacionPantallaState
    extends ConsumerState<CodigoRecuperacionPantalla> {
  bool _guardado = false;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final String codigo = ref.watch(codigoPendienteProvider) ?? '';
    final List<String> grupos = codigo.isEmpty ? <String>[] : codigo.split('-');

    // Sin salida por la flecha del sistema: hay que confirmar que se guardó.
    return PopScope(
      canPop: false,
      child: Scaffold(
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
                  Icon(
                    Icons.key_outlined,
                    size: 32,
                    color: tokens.colors.accent,
                  ),
                  SizedBox(height: tokens.space.s16),
                  Semantics(
                    header: true,
                    child: Text(l10n.codigoTitulo, style: tokens.text.h1),
                  ),
                  SizedBox(height: tokens.space.s8),
                  Text(
                    l10n.codigoMensaje,
                    style: tokens.text.body.copyWith(
                      color: tokens.colors.textMuted,
                    ),
                  ),
                  SizedBox(height: tokens.space.s24),
                  LiqCard(
                    key: const ValueKey<String>('codigo-recuperacion'),
                    color: tokens.colors.accentTint,
                    child: Semantics(
                      container: true,
                      excludeSemantics: true,
                      label:
                          '${l10n.codigoEtiqueta}: ${codigoParaLeer(codigo)}',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            l10n.codigoEtiqueta.toUpperCase(),
                            style: tokens.text.caption,
                          ),
                          SizedBox(height: tokens.space.s12),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: tokens.space.s20,
                            runSpacing: tokens.space.s8,
                            children: <Widget>[
                              for (int i = 0; i < grupos.length; i++)
                                Text(
                                  grupos[i],
                                  key: ValueKey<String>('codigo-grupo-$i'),
                                  style: tokens.text.figureM.copyWith(
                                    color: tokens.colors.accent,
                                    letterSpacing: 2,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: tokens.space.s24),
                  LiqCard(
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.space.s16,
                      vertical: tokens.space.s12,
                    ),
                    child: LiqFilaInterruptor(
                      key: const ValueKey<String>('codigo-guardado'),
                      titulo: l10n.codigoConfirmar,
                      valor: _guardado,
                      onChanged: (bool v) => setState(() => _guardado = v),
                    ),
                  ),
                  SizedBox(height: tokens.space.s24),
                  LiqButton.primary(
                    key: const ValueKey<String>('codigo-continuar'),
                    label: l10n.botonContinuar,
                    onPressed: _guardado
                        ? () => ref
                              .read(codigoPendienteProvider.notifier)
                              .descartar()
                        : null,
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
