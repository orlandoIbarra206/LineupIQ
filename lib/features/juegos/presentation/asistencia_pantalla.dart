import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/domain/entidades.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../equipo/presentation/etiquetas_equipo.dart';
import 'planificacion_args.dart';

/// Marca quiénes juegan. Devuelve el conjunto de ids presentes al pulsar
/// "Listo"; con la flecha de regreso se descartan los cambios.
class AsistenciaPantalla extends StatefulWidget {
  const AsistenciaPantalla({super.key, required this.args});

  final AsistenciaArgs args;

  @override
  State<AsistenciaPantalla> createState() => _AsistenciaPantallaState();
}

class _AsistenciaPantallaState extends State<AsistenciaPantalla> {
  late final Set<String> _presentes = <String>{...widget.args.presentes};

  List<Jugador> get _jugadores => widget.args.jugadores;

  void _alternar(String id, bool marcado) => setState(() {
    if (marcado) {
      _presentes.add(id);
    } else {
      _presentes.remove(id);
    }
  });

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final bool todos = _presentes.length == _jugadores.length;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    tokens.space.s12,
                    tokens.space.s12,
                    tokens.space.s20,
                    0,
                  ),
                  child: LiqEncabezadoAtras(
                    titulo: l10n.tituloAsistencia,
                    etiquetaVolver: l10n.botonVolver,
                    onVolver: () => context.pop(),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    tokens.space.s20 + tokens.space.s8,
                    tokens.space.s8,
                    tokens.space.s20,
                    tokens.space.s12,
                  ),
                  // Wrap: con texto grande el botón baja en vez de desbordarse.
                  child: SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: tokens.space.s12,
                      runSpacing: tokens.space.s8,
                      children: <Widget>[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _jugadores.isEmpty
                                ? l10n.asistenciaSinJugadores
                                : l10n.asistenciaResumen(
                                    _presentes.length,
                                    _jugadores.length,
                                  ),
                            style: tokens.text.bodySmall,
                          ),
                        ),
                        if (_jugadores.isNotEmpty)
                          LiqButton.secondary(
                            key: const ValueKey<String>('marcar-todos'),
                            label: todos
                                ? l10n.botonQuitarTodos
                                : l10n.botonMarcarTodos,
                            expanded: false,
                            onPressed: () => setState(() {
                              if (todos) {
                                _presentes.clear();
                              } else {
                                _presentes.addAll(
                                  _jugadores.map((Jugador j) => j.id),
                                );
                              }
                            }),
                          ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: _jugadores.isEmpty
                      ? LiqEmptyState(
                          icon: Icons.groups_outlined,
                          title: l10n.equipoVacioTitulo,
                          message: l10n.asistenciaVacio,
                        )
                      : ListView.builder(
                          padding: EdgeInsets.symmetric(
                            horizontal: tokens.space.s20,
                          ),
                          itemCount: _jugadores.length,
                          itemBuilder: (BuildContext context, int i) {
                            final Jugador j = _jugadores[i];
                            final String posicion = l10n.etiquetaPosicion(
                              j.posicion,
                            );
                            return LiqFilaSeleccion(
                              key: ValueKey<String>('asiste-${j.id}'),
                              name: j.nombre,
                              subtitle: j.numero == null
                                  ? posicion
                                  : l10n.jugadorPosicionNumero(
                                      posicion,
                                      j.numero!,
                                    ),
                              selected: _presentes.contains(j.id),
                              showDivider: i < _jugadores.length - 1,
                              onChanged: (bool v) => _alternar(j.id, v),
                            );
                          },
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
                    key: const ValueKey<String>('asistencia-listo'),
                    label: l10n.botonListo,
                    onPressed: () => context.pop(<String>{..._presentes}),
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
