import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/rutas.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../captura/domain/marcador.dart';
import '../../captura/presentation/captura_providers.dart';
import 'accion_captura_juego.dart';
import 'etiquetas_juego.dart';
import 'juegos_providers.dart';

/// Pestaña Juegos: lista por categoría y acceso a "Nuevo juego".
class JuegosPantalla extends ConsumerWidget {
  const JuegosPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final LiqTokens tokens = context.liq;
    final AsyncValue<List<Juego>> juegos = ref.watch(juegosProvider);
    final CategoriaJuego categoria = ref.watch(categoriaFiltroProvider);

    final Widget nuevoJuego = LiqButton.primary(
      key: const ValueKey<String>('nuevo-juego'),
      label: l10n.botonNuevoJuego,
      icon: Icons.add,
      onPressed: () => context.push(Rutas.juegoNuevo),
    );

    final Widget contenido = switch (juegos) {
      AsyncData(value: final List<Juego> todos) when todos.isEmpty =>
        LiqEmptyState(
          icon: Icons.sports_baseball_outlined,
          title: l10n.juegosVacioTitulo,
          message: l10n.juegosVacioMensaje,
          action: LiqButton.primary(
            key: const ValueKey<String>('nuevo-juego'),
            label: l10n.botonNuevoJuego,
            icon: Icons.add,
            expanded: false,
            onPressed: () => context.push(Rutas.juegoNuevo),
          ),
        ),
      AsyncData(value: final List<Juego> todos) => _ListaDeJuegos(
        juegos: ordenarParaLista(
          todos.where((Juego j) => j.categoria == categoria).toList(),
        ),
        boton: nuevoJuego,
      ),
      AsyncError() => LiqEmptyState(
        icon: Icons.error_outline,
        title: l10n.errorAbrirDatosTitulo,
        message: l10n.errorAbrirDatosMensaje,
        action: LiqButton.secondary(
          label: l10n.botonReintentar,
          expanded: false,
          onPressed: () => ref.invalidate(juegosProvider),
        ),
      ),
      _ => const SizedBox.shrink(),
    };

    final bool hayJuegos = juegos.value?.isNotEmpty ?? false;

    return LiqPagina(
      titulo: l10n.tituloJuegos,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (hayJuegos) ...<Widget>[
            LiqSegmentedControl(
              options: <String>[
                l10n.juegosFiltroTemporada,
                l10n.juegosFiltroAmistosos,
              ],
              selectedIndex: categoria == CategoriaJuego.temporada ? 0 : 1,
              onChanged: (int i) => ref
                  .read(categoriaFiltroProvider.notifier)
                  .elegir(
                    i == 0 ? CategoriaJuego.temporada : CategoriaJuego.amistoso,
                  ),
            ),
            SizedBox(height: tokens.space.s16),
          ],
          Expanded(child: contenido),
        ],
      ),
    );
  }
}

class _ListaDeJuegos extends StatelessWidget {
  const _ListaDeJuegos({required this.juegos, required this.boton});

  final List<Juego> juegos;
  final Widget boton;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;

    return Column(
      children: <Widget>[
        Expanded(
          child: juegos.isEmpty
              ? LiqEmptyState(
                  icon: Icons.sports_baseball_outlined,
                  title: l10n.juegosVacioCategoriaTitulo,
                  message: l10n.juegosVacioCategoriaMensaje,
                )
              : ListView.separated(
                  itemCount: juegos.length,
                  separatorBuilder: (_, _) =>
                      SizedBox(height: tokens.space.s12),
                  itemBuilder: (BuildContext context, int i) =>
                      _TarjetaJuego(juego: juegos[i]),
                ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: tokens.space.s16),
          child: boton,
        ),
      ],
    );
  }
}

class _TarjetaJuego extends ConsumerWidget {
  const _TarjetaJuego({required this.juego});

  final Juego juego;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final String fechaHora = formatearFechaHora(context, juego);

    final bool finalizado = juego.estado == EstadoJuego.finalizado;
    final bool conAccion =
        juego.estado == EstadoJuego.programado ||
        juego.estado == EstadoJuego.enCurso;
    // El marcador de un juego terminado se calcula con sus turnos guardados.
    final Marcador? marcador = finalizado
        ? ref.watch(marcadorProvider(juego.id))
        : null;

    final String estadoTexto = marcador == null
        ? l10n.etiquetaEstado(juego.estado)
        : l10n.juegoMarcadorSemantica(
            l10n.etiquetaResultado(marcador.nosotros, marcador.rival),
            marcador.nosotros,
            marcador.rival,
          );

    return LiqCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LiqPressable(
            key: ValueKey<String>('juego-${juego.id}'),
            onPressed: () => context.push(Rutas.juegoDetalle(juego.id)),
            semanticLabel:
                '${l10n.juegoContra(juego.rival)}, $fechaHora, $estadoTexto',
            borderRadius: tokens.radius.all(tokens.radius.lg),
            pressScale: 0.985,
            child: Padding(
              padding: EdgeInsets.all(tokens.space.s16),
              child: ExcludeSemantics(
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.juegoContra(juego.rival),
                            style: tokens.text.h2,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: tokens.space.s4),
                          Text(fechaHora, style: tokens.text.bodySmall),
                          if (juego.lugar != null) ...<Widget>[
                            SizedBox(height: tokens.space.s4),
                            Text(juego.lugar!, style: tokens.text.bodySmall),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(width: tokens.space.s12),
                    if (marcador == null)
                      LiqStatusPill(
                        label: l10n.etiquetaEstado(juego.estado),
                        tone: tonoDeEstado(juego.estado),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          LiqStatusPill(
                            label: l10n.etiquetaResultado(
                              marcador.nosotros,
                              marcador.rival,
                            ),
                            tone: tonoDeResultado(
                              marcador.nosotros,
                              marcador.rival,
                            ),
                          ),
                          SizedBox(height: tokens.space.s8),
                          Text(
                            l10n.marcadorEnLista(
                              marcador.nosotros,
                              marcador.rival,
                            ),
                            style: tokens.text.figureS,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (conAccion)
            Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.space.s16,
                0,
                tokens.space.s16,
                tokens.space.s16,
              ),
              child: Align(
                alignment: Alignment.centerRight,
                child: LiqButton.secondary(
                  key: ValueKey<String>('accion-${juego.id}'),
                  label: etiquetaAccionCaptura(l10n, juego.estado),
                  semanticLabel:
                      '${etiquetaAccionCaptura(l10n, juego.estado)} '
                      '${l10n.juegoContra(juego.rival)}',
                  icon: Icons.play_arrow_rounded,
                  expanded: false,
                  onPressed: () => abrirCaptura(context, ref, juego),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
