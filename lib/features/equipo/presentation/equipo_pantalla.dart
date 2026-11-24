import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/rutas.dart';
import '../../../app/proveedores.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import 'etiquetas_equipo.dart';
import 'jugadores_providers.dart';

/// Pestaña Equipo: la plantilla. Alta, edición y baja de jugadores.
class EquipoPantalla extends ConsumerWidget {
  const EquipoPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final Equipo? equipo = ref.watch(equipoActivoProvider).value;
    final AsyncValue<List<Jugador>> jugadores = ref.watch(jugadoresProvider);

    final Widget contenido = switch (jugadores) {
      AsyncData(value: final List<Jugador> lista) when lista.isEmpty =>
        LiqEmptyState(
          icon: Icons.groups_outlined,
          title: context.l10n.equipoVacioTitulo,
          message: context.l10n.equipoVacioMensaje,
          action: LiqButton.primary(
            key: const ValueKey<String>('agregar-jugador'),
            label: context.l10n.botonAgregarJugador,
            icon: Icons.add,
            expanded: false,
            onPressed: () => context.push(Rutas.jugadorNuevo),
          ),
        ),
      AsyncData(value: final List<Jugador> lista) => _Plantilla(
        jugadores: lista,
      ),
      AsyncError() => LiqEmptyState(
        icon: Icons.error_outline,
        title: context.l10n.errorAbrirDatosTitulo,
        message: context.l10n.errorAbrirDatosMensaje,
        action: LiqButton.secondary(
          label: context.l10n.botonReintentar,
          expanded: false,
          onPressed: () => ref.invalidate(jugadoresProvider),
        ),
      ),
      _ => const SizedBox.shrink(),
    };

    return LiqPagina(
      titulo: context.l10n.tituloEquipo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (equipo != null)
            _EncabezadoEquipo(
              equipo: equipo,
              cantidad: jugadores.value?.length ?? 0,
            ),
          SizedBox(height: tokens.space.s8),
          Expanded(child: contenido),
        ],
      ),
    );
  }
}

class _EncabezadoEquipo extends StatelessWidget {
  const _EncabezadoEquipo({required this.equipo, required this.cantidad});

  final Equipo equipo;
  final int cantidad;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                equipo.nombre,
                style: tokens.text.h2,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: tokens.space.s12),
            LiqStatusPill(
              label: context.l10n.etiquetaModalidad(equipo.tipoJuego),
              tone: LiqPillTone.accent,
            ),
          ],
        ),
        SizedBox(height: tokens.space.s4),
        Text(
          context.l10n.equipoCantidadJugadores(cantidad),
          style: tokens.text.bodySmall,
        ),
      ],
    );
  }
}

class _Plantilla extends StatelessWidget {
  const _Plantilla({required this.jugadores});

  final List<Jugador> jugadores;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;

    return Column(
      children: <Widget>[
        Expanded(
          child: ListView.builder(
            itemCount: jugadores.length,
            itemBuilder: (BuildContext context, int i) {
              final Jugador jugador = jugadores[i];
              final String posicion = l10n.etiquetaPosicion(jugador.posicion);
              return LiqPlayerRow(
                key: ValueKey<String>('jugador-${jugador.id}'),
                name: jugador.nombre,
                subtitle: jugador.numero == null
                    ? posicion
                    : l10n.jugadorPosicionNumero(posicion, jugador.numero!),
                showDivider: i < jugadores.length - 1,
                onTap: () => context.push(Rutas.jugadorEditar(jugador.id)),
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: tokens.space.s16),
          child: LiqButton.primary(
            key: const ValueKey<String>('agregar-jugador'),
            label: l10n.botonAgregarJugador,
            icon: Icons.add,
            onPressed: () => context.push(Rutas.jugadorNuevo),
          ),
        ),
      ],
    );
  }
}
