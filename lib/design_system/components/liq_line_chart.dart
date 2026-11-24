import 'package:flutter/material.dart';

import '../tokens/liq_colors.dart';
import '../tokens/liq_tokens.dart';

/// Gráfica de línea con área: línea de acento de 2 px, área a baja opacidad,
/// puntos, extremo final enfatizado y cuadrícula tenue. Dibujo propio
/// (`CustomPainter`), sin dependencias.
///
/// Se dibuja de izquierda a derecha al entrar, salvo que el sistema pida
/// reducir el movimiento. Con menos de dos valores no dibuja nada: no inventa
/// una tendencia.
class LiqLineChart extends StatefulWidget {
  const LiqLineChart({
    super.key,
    required this.values,
    required this.semanticLabel,
    this.xLabels,
    this.height = 140,
  });

  final List<double> values;

  /// Descripción para el lector de pantalla, por ejemplo
  /// "AVG por semana, de .250 a .312".
  final String semanticLabel;

  /// Etiquetas del eje X, una por valor. Si no coinciden en cantidad, se omiten.
  final List<String>? xLabels;
  final double height;

  @override
  State<LiqLineChart> createState() => _LiqLineChartState();
}

class _LiqLineChartState extends State<LiqLineChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final LiqTokens tokens = context.liq;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    _controller.duration = reduceMotion ? Duration.zero : tokens.motion.chart;
    if (!_started) {
      _started = true;
      if (reduceMotion) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void didUpdateWidget(LiqLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.values != widget.values &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final List<String>? labels =
        widget.xLabels != null && widget.xLabels!.length == widget.values.length
        ? widget.xLabels
        : null;

    return Semantics(
      // Nodo propio: sin `container` la descripción se fundía con los textos
      // vecinos y el lector de pantalla no la anunciaba por separado.
      container: true,
      label: widget.semanticLabel,
      image: true,
      child: ExcludeSemantics(
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? _) => CustomPaint(
              painter: _LineChartPainter(
                values: widget.values,
                labels: labels,
                colors: tokens.colors,
                labelStyle: tokens.text.navLabel,
                textScaler: MediaQuery.textScalerOf(context),
                progress: Curves.easeOutCubic.transform(_controller.value),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.values,
    required this.labels,
    required this.colors,
    required this.labelStyle,
    required this.textScaler,
    required this.progress,
  });

  final List<double> values;
  final List<String>? labels;
  final LiqColors colors;
  final TextStyle labelStyle;
  final TextScaler textScaler;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    const double padX = 10;
    const double padTop = 14;
    final double padBottom = labels == null ? 12 : 26;
    final Rect plot = Rect.fromLTRB(
      padX,
      padTop,
      size.width - padX,
      size.height - padBottom,
    );

    // Cuadrícula tenue.
    final Paint grid = Paint()
      ..color = colors.border.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    for (int i = 0; i < 3; i++) {
      final double y = plot.top + plot.height * i / 2;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
    }

    double minV = values.reduce((double a, double b) => a < b ? a : b);
    double maxV = values.reduce((double a, double b) => a > b ? a : b);
    if (maxV - minV < 1e-9) {
      minV -= 0.5;
      maxV += 0.5;
    }
    final double margin = (maxV - minV) * 0.12;
    minV -= margin;
    maxV += margin;

    final List<Offset> points = <Offset>[
      for (int i = 0; i < values.length; i++)
        Offset(
          plot.left + plot.width * i / (values.length - 1),
          plot.bottom - plot.height * (values[i] - minV) / (maxV - minV),
        ),
    ];

    // Se revela de izquierda a derecha.
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(
        0,
        0,
        plot.left + plot.width * progress + padX,
        size.height,
      ),
    );

    final Path line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final Offset p in points.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    final Path area = Path.from(line)
      ..lineTo(points.last.dx, plot.bottom)
      ..lineTo(points.first.dx, plot.bottom)
      ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            colors.accent.withValues(alpha: 0.28),
            colors.accent.withValues(alpha: 0),
          ],
        ).createShader(plot),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = colors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawCircle(points[i], 3, Paint()..color = colors.accent);
    }
    // Extremo final enfatizado.
    final Offset end = points.last;
    canvas.drawCircle(
      end,
      8,
      Paint()..color = colors.accent.withValues(alpha: 0.25),
    );
    canvas.drawCircle(end, 4.5, Paint()..color = colors.accent);
    canvas.restore();

    if (labels != null) {
      for (int i = 0; i < points.length; i++) {
        final TextPainter tp = TextPainter(
          text: TextSpan(text: labels![i], style: labelStyle),
          textDirection: TextDirection.ltr,
          textScaler: textScaler,
          maxLines: 1,
        )..layout();
        final double x = (points[i].dx - tp.width / 2).clamp(
          0,
          size.width - tp.width,
        );
        tp.paint(canvas, Offset(x, size.height - tp.height - 2));
      }
    }
  }

  @override
  bool shouldRepaint(_LineChartPainter old) =>
      old.progress != progress ||
      old.values != values ||
      old.labels != labels ||
      old.colors != colors ||
      old.textScaler != textScaler;
}
