import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/proveedores.dart';
import '../../../app/rutas.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../captura/presentation/captura_providers.dart';
import '../../estadisticas/domain/estadisticas_resumen.dart';
import '../../estadisticas/domain/formato_estadistico.dart';
import '../../estadisticas/domain/juego_con_turnos.dart';
import '../../estadisticas/domain/vista_estadisticas.dart';
import '../../estadisticas/presentation/estadisticas_providers.dart';
import '../../estadisticas/presentation/etiquetas_estadisticas.dart';
import '../../juegos/presentation/accion_captura_juego.dart';
import '../../juegos/presentation/etiquetas_juego.dart';
import '../../juegos/presentation/juegos_providers.dart';
import '../domain/inicio.dart';

/// Si Inicio ofrece el catálogo del sistema de diseño: solo en compilaciones de
/// depuración. Las capturas para la tienda lo apagan.
final mostrarCatalogoProvider = Provider<bool>((Ref ref) => kDebugMode);

/// Pestaña Inicio: el saludo, el próximo juego con su botón para anotarlo y
/// los números clave del equipo (récord, AVG, OPS, líder y último juego).
class InicioPantalla extends ConsumerWidget {
  const InicioPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final DateTime ahora = ref.watch(relojProvider)();
    final List<Juego> juegos = ref.watch(juegosProvider).value ?? <Juego>[];
    final List<JuegoConTurnos> conTurnos =
        ref.watch(juegosConTurnosProvider).value ?? <JuegoConTurnos>[];
    final VistaEstadisticas? vista = ref.watch(vistaEstadisticasProvider).value;
    final Map<String, Jugador> jugadores = <String, Jugador>{
      for (final Jugador j
          in ref.watch(jugadoresConBajasProvider).value ?? const <Jugador>[])
        j.id: j,
    };

    final Juego? proximo = elegirProximoJuego(juegos, ahora);
    final JuegoConTurnos? ultimo = conTurnos
        .where((JuegoConTurnos j) => j.finalizado)
        .lastOrNull;

    final String saludo = switch (saludoPara(ahora)) {
      Saludo.manana => l10n.inicioSaludoManana,
      Saludo.tarde => l10n.inicioSaludoTarde,
      Saludo.noche => l10n.inicioSaludoNoche,
    };

    return LiqPagina(
      titulo: saludo,
      accion: LiqPressable(
        key: const ValueKey<String>('abrir-ajustes'),
        semanticLabel: l10n.ajustesAbrir,
        onPressed: () => context.push(Rutas.ajustes),
        borderRadius: tokens.radius.all(tokens.radius.pill),
        child: Icon(
          Icons.settings_outlined,
          size: 24,
          color: tokens.colors.textPrimary,
        ),
      ),
      child: ListView(
        padding: EdgeInsets.only(bottom: tokens.space.s24),
        children: <Widget>[
          Text(formatearFecha(context, ahora), style: tokens.text.bodySmall),
          SizedBox(height: tokens.space.s20),
          if (proximo == null)
            const _ProximoVacio()
          else
            _TarjetaProximo(juego: proximo),
          // Sin un solo turno anotado no hay números que mostrar: se evita una
          // fila de "—" en el primer uso.
          if (vista != null && conTurnos.isNotEmpty) ...<Widget>[
            SizedBox(height: tokens.space.s24),
            _Metricas(vista: vista),
            SizedBox(height: tokens.space.s16),
            _Lider(vista: vista, jugadores: jugadores),
          ],
          if (ultimo != null) ...<Widget>[
            SizedBox(height: tokens.space.s16),
            _UltimoJuego(juego: ultimo, jugadores: jugadores),
          ],
          if (ref.watch(mostrarCatalogoProvider)) ...<Widget>[
            SizedBox(height: tokens.space.s24),
            Align(
              alignment: Alignment.centerLeft,
              child: LiqButton.secondary(
                label: l10n.debugAbrirCatalogo,
                expanded: false,
                onPressed: () => context.push(Rutas.galeria),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Sin juegos por jugar: explica qué verá aquí y ofrece programar el primero.
class _ProximoVacio extends StatelessWidget {
  const _ProximoVacio();

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;

    return LiqCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.inicioVacioTitulo, style: tokens.text.h2),
          SizedBox(height: tokens.space.s8),
          Text(
            l10n.inicioVacioMensaje,
            style: tokens.text.body.copyWith(color: tokens.colors.textMuted),
          ),
          SizedBox(height: tokens.space.s16),
          LiqButton.primary(
            key: const ValueKey<String>('programar-juego'),
            label: l10n.inicioProgramarJuego,
            icon: Icons.add,
            onPressed: () => context.push(Rutas.juegoNuevo),
          ),
        ],
      ),
    );
  }
}

/// El juego en curso o el próximo programado, con el botón para anotarlo.
class _TarjetaProximo extends ConsumerWidget {
  const _TarjetaProximo({required this.juego});

  final Juego juego;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final bool enCurso = juego.estado == EstadoJuego.enCurso;

    return LiqCard(
      key: const ValueKey<String>('proximo-juego'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            (enCurso ? l10n.inicioJuegoEnCurso : l10n.inicioProximoJuego)
                .toUpperCase(),
            style: tokens.text.caption,
          ),
          SizedBox(height: tokens.space.s8),
          Text(
            l10n.juegoContra(juego.rival),
            style: tokens.text.h2,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: tokens.space.s4),
          Text(
            formatearFechaHora(context, juego),
            style: tokens.text.bodySmall,
          ),
          if (juego.lugar != null) ...<Widget>[
            SizedBox(height: tokens.space.s4),
            Text(juego.lugar!, style: tokens.text.bodySmall),
          ],
          SizedBox(height: tokens.space.s16),
          LiqButton.primary(
            key: const ValueKey<String>('anotar-juego'),
            label: enCurso
                ? l10n.botonContinuarCaptura
                : l10n.inicioAnotarJuego,
            icon: Icons.play_arrow_rounded,
            onPressed: () => abrirCaptura(context, ref, juego),
          ),
        ],
      ),
    );
  }
}

/// Récord, AVG y OPS del equipo con el filtro elegido en Stats.
class _Metricas extends StatelessWidget {
  const _Metricas({required this.vista});

  final VistaEstadisticas vista;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final RecordJuegos r = vista.record;
    final String record = r.total == 0
        ? sinDato
        : r.empatados == 0
        ? '${r.ganados}-${r.perdidos}'
        : '${r.ganados}-${r.perdidos}-${r.empatados}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            l10n.etiquetaFiltro(vista.filtro).toUpperCase(),
            style: tokens.text.caption,
          ),
        ),
        SizedBox(height: tokens.space.s8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: LiqMetricCard(
                  key: const ValueKey<String>('inicio-record'),
                  label: l10n.inicioRecord,
                  value: record,
                  semanticLabel: l10n.inicioRecordSemantica(
                    r.ganados,
                    r.perdidos,
                    r.empatados,
                  ),
                ),
              ),
              SizedBox(width: tokens.space.s8),
              Expanded(
                child: LiqMetricCard(
                  key: const ValueKey<String>('inicio-avg'),
                  label: l10n.statsAvg,
                  value: formatearPromedio(vista.equipo.avg),
                  semanticLabel:
                      '${l10n.statsAvgNombre} ${formatearPromedio(vista.equipo.avg)}',
                ),
              ),
              SizedBox(width: tokens.space.s8),
              Expanded(
                child: LiqMetricCard(
                  key: const ValueKey<String>('inicio-ops'),
                  label: l10n.statsOps,
                  value: formatearPromedio(vista.equipo.ops),
                  emphasis: LiqMetricEmphasis.tinted,
                  semanticLabel:
                      '${l10n.statsOpsNombre} ${formatearPromedio(vista.equipo.ops)}',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// El mejor bateador con el filtro elegido, con una barra proporcional a su AVG.
class _Lider extends StatelessWidget {
  const _Lider({required this.vista, required this.jugadores});

  final VistaEstadisticas vista;
  final Map<String, Jugador> jugadores;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final String? id = vista.liderId;
    final EstadisticasResumen? r = id == null ? null : vista.deJugador(id);
    final String nombre = id == null ? '' : jugadores[id]?.nombre ?? sinDato;
    final double? avg = r?.avg;

    return LiqCard(
      key: const ValueKey<String>('inicio-lider'),
      child: id == null || r == null || avg == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  l10n.inicioLiderTitulo.toUpperCase(),
                  style: tokens.text.caption,
                ),
                SizedBox(height: tokens.space.s8),
                Text(
                  l10n.inicioLiderSin(minimoAlBatParaLider),
                  style: tokens.text.body.copyWith(
                    color: tokens.colors.textMuted,
                  ),
                ),
              ],
            )
          : Semantics(
              container: true,
              excludeSemantics: true,
              label:
                  '${l10n.inicioLiderTitulo}: '
                  '${l10n.inicioLiderSemantica(nombre, formatearPromedio(avg), r.alBat)}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l10n.inicioLiderTitulo.toUpperCase(),
                    style: tokens.text.caption,
                  ),
                  SizedBox(height: tokens.space.s12),
                  Row(
                    children: <Widget>[
                      LiqAvatar(name: nombre),
                      SizedBox(width: tokens.space.s12),
                      Expanded(
                        child: Text(
                          nombre,
                          style: tokens.text.bodyStrong,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: tokens.space.s12),
                      Text(
                        formatearPromedio(avg),
                        style: tokens.text.figureM.copyWith(
                          color: tokens.colors.accent,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: tokens.space.s12),
                  _Barra(fraccion: avg),
                ],
              ),
            ),
    );
  }
}

/// Barra de progreso de 6 dp: la parte llena es [fraccion] (0 a 1).
class _Barra extends StatelessWidget {
  const _Barra({required this.fraccion});

  final double fraccion;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final BorderRadius radio = tokens.radius.all(tokens.radius.pill);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.colors.surfaceAlt,
        borderRadius: radio,
      ),
      child: SizedBox(
        height: 6,
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: fraccion.clamp(0.0, 1.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tokens.colors.accent,
                borderRadius: radio,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

/// El último juego terminado: resultado, marcador y quien más hits conectó.
class _UltimoJuego extends StatelessWidget {
  const _UltimoJuego({required this.juego, required this.jugadores});

  final JuegoConTurnos juego;
  final Map<String, Jugador> jugadores;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final int nosotros = juego.marcador.nosotros;
    final int rival = juego.marcador.rival;
    final String resultado = l10n.etiquetaResultado(nosotros, rival);
    final destacado = destacadoDelJuego(juego);

    return LiqCard(
      key: const ValueKey<String>('inicio-ultimo-juego'),
      onTap: () => context.push(Rutas.juegoDetalle(juego.juego.id)),
      semanticLabel:
          '${l10n.inicioUltimoJuegoTitulo}: '
          '${l10n.inicioUltimoSemantica(juego.juego.rival, resultado, nosotros, rival)}'
          '${destacado == null ? '' : '. ${l10n.inicioUltimoDestacado(jugadores[destacado.jugadorId]?.nombre ?? sinDato, destacado.hits, destacado.alBat)}'}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.inicioUltimoJuegoTitulo.toUpperCase(),
              style: tokens.text.caption,
            ),
            SizedBox(height: tokens.space.s8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.juegoContra(juego.juego.rival),
                        style: tokens.text.h2,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: tokens.space.s4),
                      Text(
                        formatearFechaHora(context, juego.juego),
                        style: tokens.text.bodySmall,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: tokens.space.s12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    LiqStatusPill(
                      label: resultado,
                      tone: tonoDeResultado(nosotros, rival),
                    ),
                    SizedBox(height: tokens.space.s8),
                    Text(
                      l10n.marcadorEnLista(nosotros, rival),
                      style: tokens.text.figureS,
                    ),
                  ],
                ),
              ],
            ),
            if (destacado != null) ...<Widget>[
              SizedBox(height: tokens.space.s12),
              Text(
                l10n.inicioUltimoDestacado(
                  jugadores[destacado.jugadorId]?.nombre ?? sinDato,
                  destacado.hits,
                  destacado.alBat,
                ),
                style: tokens.text.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
