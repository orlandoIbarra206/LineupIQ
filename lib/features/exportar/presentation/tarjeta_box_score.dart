import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../core/errors/falla.dart';
import '../../../design_system/design_system.dart';
import '../../juegos/domain/box_score.dart';
import '../../juegos/presentation/etiquetas_juego.dart';
import '../../juegos/presentation/tablas_box_score.dart';
import '../domain/textos_box_score.dart';

/// La tarjeta que se convierte en la imagen del box score: el marcador, las
/// carreras por entrada y el box score de cada bateador, con la marca de
/// LineupIQ. Usa el tema oscuro de la app.
///
/// Su ancho es fijo (el que necesitan las tablas, 380 como mínimo) y no cambia
/// con el tamaño de texto del teléfono: así la imagen sale igual para todos.
class TarjetaBoxScore extends StatelessWidget {
  const TarjetaBoxScore({super.key, required this.datos, required this.textos});

  final DatosBoxScore datos;
  final TextosBoxScore textos;

  /// Márgenes de la tarjeta y de las tablas que se suman al ancho de su
  /// contenido: 20 a cada lado, más 12 de relleno y 1 de borde por lado.
  static const double _margenes = 2 * 20 + 2 * 12 + 2;

  /// Ancho de la tarjeta (y de la imagen, en puntos lógicos): el que necesitan\n  /// las tablas con la columna de nombres ancha, 380 como mínimo.
  static double anchoPara(DatosBoxScore datos) => math.max(
    380,
    anchoMinimoTablas(
          datos,
          etiquetaMarcador: etiquetaMarcadorExportada,
          etiquetaBox: etiquetaBoxExportada,
        ) +
        _margenes,
  );

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final String equipo = datos.nombreEquipo.isEmpty ? '—' : datos.nombreEquipo;

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: DecoratedBox(
        decoration: BoxDecoration(color: tokens.colors.background),
        child: SizedBox(
          width: anchoPara(datos),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'LINEUPIQ',
                        style: tokens.text.caption.copyWith(
                          color: tokens.colors.accent,
                          letterSpacing: 3,
                        ),
                      ),
                    ),
                    LiqStatusPill(
                      label: textos.resultado,
                      tone: tonoDeResultado(datos.nosotros, datos.rival),
                    ),
                  ],
                ),
                SizedBox(height: tokens.space.s16),
                LiqCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _Equipo(
                          nombre: equipo,
                          carreras: datos.nosotros,
                          alineacion: CrossAxisAlignment.start,
                        ),
                      ),
                      SizedBox(width: tokens.space.s12),
                      Expanded(
                        child: _Equipo(
                          nombre: datos.juego.rival,
                          carreras: datos.rival,
                          alineacion: CrossAxisAlignment.end,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: tokens.space.s8),
                Text(textos.detalle, style: tokens.text.bodySmall),
                SizedBox(height: tokens.space.s20),
                Text(
                  textos.marcadorPorEntrada.toUpperCase(),
                  style: tokens.text.caption,
                ),
                SizedBox(height: tokens.space.s8),
                TablaMarcadorPorEntrada(
                  datos: datos,
                  desplazable: false,
                  etiquetaMinima: etiquetaMarcadorExportada,
                ),
                SizedBox(height: tokens.space.s20),
                Text(textos.boxScore.toUpperCase(), style: tokens.text.caption),
                SizedBox(height: tokens.space.s8),
                if (datos.sinTurnos)
                  Text(
                    textos.sinTurnos,
                    style: tokens.text.body.copyWith(
                      color: tokens.colors.textMuted,
                    ),
                  )
                else
                  TablaBoxScore(
                    datos: datos,
                    desplazable: false,
                    etiquetaMinima: etiquetaBoxExportada,
                  ),
                SizedBox(height: tokens.space.s16),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(textos.pie, style: tokens.text.caption),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Equipo extends StatelessWidget {
  const _Equipo({
    required this.nombre,
    required this.carreras,
    required this.alineacion,
  });

  final String nombre;
  final int carreras;
  final CrossAxisAlignment alineacion;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    return Column(
      crossAxisAlignment: alineacion,
      children: <Widget>[
        Text(
          nombre.toUpperCase(),
          style: tokens.text.caption,
          textAlign: alineacion == CrossAxisAlignment.end
              ? TextAlign.end
              : TextAlign.start,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(height: tokens.space.s4),
        Text('$carreras', style: tokens.text.display),
      ],
    );
  }
}

/// Convierte lo que dibuja el [RepaintBoundary] de [clave] en un PNG.
///
/// [pixelRatio] 3 deja una imagen nítida de 1080 px de ancho para una tarjeta
/// de 360 puntos. Lanza una `Falla` si la vista previa todavía no está pintada
/// o la imagen no se pudo codificar.
Future<Uint8List> capturarPng(GlobalKey clave, {double pixelRatio = 3}) async {
  final RenderObject? objeto = clave.currentContext?.findRenderObject();
  if (objeto is! RenderRepaintBoundary) {
    throw const FallaRegla('La vista previa del box score no está lista');
  }
  // En modo debug, un cuadro recién construido todavía puede estar pendiente
  // de pintarse: se espera a que termine antes de capturarlo.
  if (objeto.debugNeedsPaint) {
    await WidgetsBinding.instance.endOfFrame;
  }
  final ui.Image imagen = await objeto.toImage(pixelRatio: pixelRatio);
  try {
    final ByteData? datos = await imagen.toByteData(
      format: ui.ImageByteFormat.png,
    );
    if (datos == null) {
      throw const FallaDatos('No se pudo codificar la imagen del box score');
    }
    return datos.buffer.asUint8List();
  } finally {
    imagen.dispose();
  }
}
