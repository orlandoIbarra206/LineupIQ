import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../captura/domain/marcador.dart';
import '../domain/box_score.dart';
import 'etiquetas_juego.dart';
import 'box_score_providers.dart';
import 'tablas_box_score.dart';

/// Marcador de un juego en curso o finalizado. En un juego finalizado añade el
/// marcador por entrada y el box score de cada bateador.
class ResumenJuego extends ConsumerWidget {
  const ResumenJuego({super.key, required this.juego});

  final Juego juego;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;

    final DatosBoxScore? datos = ref
        .watch(datosBoxScoreProvider(juego.id))
        .value;
    if (datos == null) return const SizedBox.shrink();
    final String nombreEquipo = datos.nombreEquipo;
    final bool finalizado = juego.estado == EstadoJuego.finalizado;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _TarjetaMarcador(
          nombreEquipo: nombreEquipo,
          nombreRival: juego.rival,
          marcador: datos.marcador,
          finalizado: finalizado,
        ),
        if (finalizado) ...<Widget>[
          SizedBox(height: tokens.space.s24),
          _Titulo(l10n.marcadorPorEntradaTitulo),
          SizedBox(height: tokens.space.s8),
          TablaMarcadorPorEntrada(datos: datos),
          SizedBox(height: tokens.space.s24),
          _Titulo(l10n.boxScoreTitulo),
          SizedBox(height: tokens.space.s8),
          if (datos.sinTurnos)
            Text(
              l10n.boxScoreVacio,
              style: tokens.text.body.copyWith(color: tokens.colors.textMuted),
            )
          else
            TablaBoxScore(datos: datos),
        ] else ...<Widget>[
          SizedBox(height: tokens.space.s16),
          Text(l10n.detalleEnCursoNota, style: tokens.text.bodySmall),
        ],
      ],
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(texto.toUpperCase(), style: context.liq.text.caption),
    );
  }
}

/// Los dos equipos con sus carreras y, en un juego finalizado, el resultado.
class _TarjetaMarcador extends StatelessWidget {
  const _TarjetaMarcador({
    required this.nombreEquipo,
    required this.nombreRival,
    required this.marcador,
    required this.finalizado,
  });

  final String nombreEquipo;
  final String nombreRival;
  final Marcador marcador;
  final bool finalizado;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final String equipo = nombreEquipo.isEmpty ? '—' : nombreEquipo;
    final String resultado = l10n.etiquetaResultado(
      marcador.nosotros,
      marcador.rival,
    );
    final String descripcion = l10n.capturaMarcadorSemantica(
      equipo,
      marcador.nosotros,
      nombreRival,
      marcador.rival,
    );

    return LiqCard(
      child: Semantics(
        container: true,
        excludeSemantics: true,
        label: finalizado ? '$resultado. $descripcion' : descripcion,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        equipo.toUpperCase(),
                        style: tokens.text.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: tokens.space.s4),
                      Text('${marcador.nosotros}', style: tokens.text.display),
                    ],
                  ),
                ),
                SizedBox(width: tokens.space.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        nombreRival.toUpperCase(),
                        style: tokens.text.caption,
                        textAlign: TextAlign.end,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: tokens.space.s4),
                      Text('${marcador.rival}', style: tokens.text.display),
                    ],
                  ),
                ),
              ],
            ),
            if (finalizado) ...<Widget>[
              SizedBox(height: tokens.space.s12),
              Align(
                alignment: Alignment.centerLeft,
                child: LiqStatusPill(
                  label: resultado,
                  tone: tonoDeResultado(marcador.nosotros, marcador.rival),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
