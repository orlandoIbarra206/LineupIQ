import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/domain/entidades.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../equipo/presentation/etiquetas_equipo.dart';
import 'planificacion_args.dart';

/// Arma el orden al bat: arrastra para reordenar, toca para quitar o agregar.
/// Solo se ofrece a quienes están presentes. Devuelve la lista de ids al
/// pulsar "Listo"; con la flecha de regreso se descartan los cambios.
class OrdenAlBatPantalla extends StatefulWidget {
  const OrdenAlBatPantalla({super.key, required this.args});

  final OrdenArgs args;

  @override
  State<OrdenAlBatPantalla> createState() => _OrdenAlBatPantallaState();
}

class _OrdenAlBatPantallaState extends State<OrdenAlBatPantalla> {
  late final List<String> _orden = <String>[
    // Solo quienes siguen presentes.
    for (final String id in widget.args.orden)
      if (widget.args.presentes.contains(id)) id,
  ];

  late final Map<String, Jugador> _porId = <String, Jugador>{
    for (final Jugador j in widget.args.jugadores) j.id: j,
  };

  int get _maximo => widget.args.maximo;
  bool get _lleno => _orden.length >= _maximo;

  /// Presentes que todavía no están en el orden, en el orden de la plantilla.
  List<Jugador> get _disponibles => <Jugador>[
    for (final Jugador j in widget.args.jugadores)
      if (widget.args.presentes.contains(j.id) && !_orden.contains(j.id)) j,
  ];

  void _agregar(String id) {
    if (_lleno) return;
    setState(() => _orden.add(id));
  }

  void _quitar(String id) => setState(() => _orden.remove(id));

  /// `onReorderItem` ya entrega el destino ajustado por el elemento que sale.
  void _mover(int viejo, int nuevo) {
    setState(() => _orden.insert(nuevo, _orden.removeAt(viejo)));
  }

  void _agregarATodos() => setState(() {
    for (final Jugador j in _disponibles) {
      if (_lleno) break;
      _orden.add(j.id);
    }
  });

  String _subtitulo(Jugador j) {
    final AppLocalizations l10n = context.l10n;
    final String posicion = l10n.etiquetaPosicion(j.posicion);
    return j.numero == null
        ? posicion
        : l10n.jugadorPosicionNumero(posicion, j.numero!);
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final List<Jugador> disponibles = _disponibles;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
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
                        titulo: l10n.tituloOrdenAlBat,
                        etiquetaVolver: l10n.botonVolver,
                        onVolver: () => context.pop(),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          tokens.space.s16 + tokens.space.s8,
                          tokens.space.s4,
                          0,
                          tokens.space.s16,
                        ),
                        child: Text(
                          l10n.subtituloOrdenAlBat,
                          style: tokens.text.bodySmall,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(left: tokens.space.s8),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                '${l10n.ordenSeccionEnOrden.toUpperCase()} '
                                '(${_orden.length}/$_maximo)',
                                style: tokens.text.caption,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: tokens.space.s8),
                      if (_orden.isEmpty)
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            tokens.space.s8,
                            tokens.space.s8,
                            0,
                            tokens.space.s16,
                          ),
                          child: Text(
                            widget.args.presentes.isEmpty
                                ? l10n.ordenSinPresentes
                                : l10n.ordenVacio,
                            style: tokens.text.body.copyWith(
                              color: tokens.colors.textMuted,
                            ),
                          ),
                        )
                      else
                        Padding(
                          padding: EdgeInsets.only(left: tokens.space.s8),
                          child: ReorderableListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            buildDefaultDragHandles: false,
                            itemCount: _orden.length,
                            onReorderItem: _mover,
                            proxyDecorator:
                                (Widget hijo, int i, Animation<double> a) =>
                                    Material(
                                      type: MaterialType.transparency,
                                      child: hijo,
                                    ),
                            itemBuilder: (BuildContext context, int i) {
                              final Jugador j = _porId[_orden[i]]!;
                              return _FilaOrden(
                                key: ValueKey<String>('orden-${j.id}'),
                                indice: i,
                                jugador: j,
                                subtitulo: _subtitulo(j),
                                onQuitar: () => _quitar(j.id),
                              );
                            },
                          ),
                        ),
                      SizedBox(height: tokens.space.s12),
                      Padding(
                        padding: EdgeInsets.only(left: tokens.space.s8),
                        child: Wrap(
                          spacing: tokens.space.s8,
                          runSpacing: tokens.space.s8,
                          children: <Widget>[
                            LiqButton.secondary(
                              key: const ValueKey<String>('agregar-a-todos'),
                              label: l10n.botonAgregarATodos,
                              expanded: false,
                              onPressed: disponibles.isEmpty || _lleno
                                  ? null
                                  : _agregarATodos,
                            ),
                            LiqButton.secondary(
                              key: const ValueKey<String>('vaciar-orden'),
                              label: l10n.botonVaciarOrden,
                              expanded: false,
                              onPressed: _orden.isEmpty
                                  ? null
                                  : () => setState(_orden.clear),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: tokens.space.s24),
                      Padding(
                        padding: EdgeInsets.only(left: tokens.space.s8),
                        child: Text(
                          l10n.ordenSeccionDisponibles.toUpperCase(),
                          style: tokens.text.caption,
                        ),
                      ),
                      SizedBox(height: tokens.space.s8),
                      Padding(
                        padding: EdgeInsets.only(left: tokens.space.s8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (_lleno)
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  l10n.ordenLleno(_maximo),
                                  style: tokens.text.bodySmall,
                                ),
                              )
                            else if (disponibles.isEmpty &&
                                widget.args.presentes.isNotEmpty)
                              Text(
                                l10n.ordenSinDisponibles,
                                style: tokens.text.bodySmall,
                              ),
                            for (final Jugador j in disponibles)
                              _FilaDisponible(
                                key: ValueKey<String>('disponible-${j.id}'),
                                jugador: j,
                                subtitulo: _subtitulo(j),
                                onAgregar: _lleno ? null : () => _agregar(j.id),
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
                    key: const ValueKey<String>('orden-listo'),
                    label: l10n.botonListo,
                    onPressed: () => context.pop(List<String>.of(_orden)),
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

/// Un bateador del orden: número, nombre, quitar y asa para arrastrar.
class _FilaOrden extends StatelessWidget {
  const _FilaOrden({
    super.key,
    required this.indice,
    required this.jugador,
    required this.subtitulo,
    required this.onQuitar,
  });

  final int indice;
  final Jugador jugador;
  final String subtitulo;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final BorderRadius radius = tokens.radius.all(tokens.radius.md);

    return Padding(
      padding: EdgeInsets.only(bottom: tokens.space.s8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.colors.surface,
          borderRadius: radius,
          border: Border.all(color: tokens.colors.border),
        ),
        child: Padding(
          padding: EdgeInsets.only(left: tokens.space.s12),
          child: Row(
            children: <Widget>[
              Semantics(
                label: l10n.ordenPosicionBateador(indice + 1),
                child: ExcludeSemantics(
                  child: SizedBox(
                    width: 28,
                    child: Text(
                      '${indice + 1}',
                      style: tokens.text.figureS.copyWith(
                        color: tokens.colors.accent,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: MergeSemantics(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: tokens.space.s8),
                    child: Row(
                      children: <Widget>[
                        LiqAvatar(name: jugador.nombre, size: 36),
                        SizedBox(width: tokens.space.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                jugador.nombre,
                                style: tokens.text.bodyStrong,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(subtitulo, style: tokens.text.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              LiqPressable(
                semanticLabel:
                    '${l10n.accionQuitarDelOrden}: ${jugador.nombre}',
                onPressed: onQuitar,
                borderRadius: tokens.radius.all(tokens.radius.pill),
                child: Icon(
                  Icons.close,
                  size: 22,
                  color: tokens.colors.textMuted,
                ),
              ),
              ReorderableDragStartListener(
                index: indice,
                child: Semantics(
                  label: l10n.accionArrastrar,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(
                      Icons.drag_handle,
                      size: 24,
                      color: tokens.colors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaDisponible extends StatelessWidget {
  const _FilaDisponible({
    super.key,
    required this.jugador,
    required this.subtitulo,
    required this.onAgregar,
  });

  final Jugador jugador;
  final String subtitulo;
  final VoidCallback? onAgregar;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;

    return LiqPressable(
      semanticLabel:
          '${context.l10n.accionAgregarAlOrden}: ${jugador.nombre}, $subtitulo',
      onPressed: onAgregar,
      pressScale: 0.99,
      minSize: const Size(0, 56),
      child: ExcludeSemantics(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: tokens.space.s8),
          child: Row(
            children: <Widget>[
              LiqAvatar(name: jugador.nombre, size: 36),
              SizedBox(width: tokens.space.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(jugador.nombre, style: tokens.text.bodyStrong),
                    Text(subtitulo, style: tokens.text.bodySmall),
                  ],
                ),
              ),
              Icon(
                Icons.add_circle_outline,
                size: 24,
                color: tokens.colors.accent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
