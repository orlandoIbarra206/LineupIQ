import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/liq_colors.dart';
import '../tokens/liq_tokens.dart';
import 'liq_pressable.dart';

/// Base del diamante, numerada como en el campo.
enum LiqBase { first, second, third }

/// Diamante dibujado a medida: rombo con borde, bases como cuadrados rotados
/// (ocupada = relleno de acento, vacía = contorno de acento) y home en blanco.
///
/// Si [onBaseTap] no es nulo, cada base es un botón de 48 dp para corregir
/// corredores a mano. Si es nulo, el diamante es solo informativo.
class LiqDiamond extends StatelessWidget {
  const LiqDiamond({
    super.key,
    required this.occupied,
    this.onBaseTap,
    this.size = 220,
    this.semanticLabel,
  });

  /// Bases con corredor.
  final Set<LiqBase> occupied;
  final ValueChanged<LiqBase>? onBaseTap;
  final double size;

  /// Descripción para el lector de pantalla. Si es nula se arma una genérica
  /// (por ejemplo, con los nombres de los corredores conviene pasar la propia).
  final String? semanticLabel;

  static const Map<LiqBase, String> _names = <LiqBase, String>{
    LiqBase.first: 'primera',
    LiqBase.second: 'segunda',
    LiqBase.third: 'tercera',
  };

  /// Posición normalizada (−1..1 desde el centro) de cada base.
  static Offset _unit(LiqBase base) => switch (base) {
    LiqBase.first => const Offset(1, 0),
    LiqBase.second => const Offset(0, -1),
    LiqBase.third => const Offset(-1, 0),
  };

  String get _summary {
    if (occupied.isEmpty) return 'Bases vacías';
    if (occupied.length == 3) return 'Bases llenas';
    final List<String> names = <String>[
      for (final LiqBase b in LiqBase.values)
        if (occupied.contains(b)) _names[b]!,
    ];
    return 'Corredores en ${names.join(' y ')}';
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final double radius = size * 0.34;
    final Offset center = Offset(size / 2, size / 2 - size * 0.02);

    final Duration duracion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : tokens.motion.base;

    // El relleno de cada base se anima al ocupar o liberar la base.
    Widget animada(LiqBase base, Widget Function(double) construir) =>
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: occupied.contains(base) ? 1 : 0),
          duration: duracion,
          curve: Curves.easeOutCubic,
          builder: (BuildContext _, double valor, Widget? _) =>
              construir(valor),
        );

    final Widget painted = animada(
      LiqBase.first,
      (double a) => animada(
        LiqBase.second,
        (double b) => animada(
          LiqBase.third,
          (double c) => CustomPaint(
            size: Size.square(size),
            painter: _DiamondPainter(
              colors: tokens.colors,
              fills: <double>[a, b, c],
              radius: radius,
              center: center,
            ),
          ),
        ),
      ),
    );
    return SizedBox.square(
      dimension: size,
      child: onBaseTap == null
          ? Semantics(
              // Nodo propio: sin `container` el rombo se fusionaba con los
              // textos vecinos y su descripción no se leía por separado.
              container: true,
              label: semanticLabel ?? _summary,
              image: true,
              child: ExcludeSemantics(child: painted),
            )
          : Stack(
              children: <Widget>[
                Positioned.fill(child: ExcludeSemantics(child: painted)),
                for (final LiqBase base in LiqBase.values)
                  Positioned(
                    left: center.dx + _unit(base).dx * radius - 24,
                    top: center.dy + _unit(base).dy * radius - 24,
                    width: 48,
                    height: 48,
                    child: LiqPressable(
                      selected: occupied.contains(base),
                      semanticLabel:
                          'Base ${_names[base]}, '
                          '${occupied.contains(base) ? 'con corredor' : 'vacía'}',
                      borderRadius: tokens.radius.all(tokens.radius.sm),
                      haptic: true,
                      onPressed: () => onBaseTap!(base),
                      child: const SizedBox.square(dimension: 48),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _DiamondPainter extends CustomPainter {
  _DiamondPainter({
    required this.colors,
    required this.fills,
    required this.radius,
    required this.center,
  });

  final LiqColors colors;

  /// Relleno de primera, segunda y tercera (0 vacía, 1 ocupada).
  final List<double> fills;
  final double radius;
  final Offset center;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset home = center + Offset(0, radius);
    final Offset first = center + Offset(radius, 0);
    final Offset second = center + Offset(0, -radius);
    final Offset third = center - Offset(radius, 0);

    // Rombo del campo.
    final Path field = Path()
      ..moveTo(home.dx, home.dy)
      ..lineTo(first.dx, first.dy)
      ..lineTo(second.dx, second.dy)
      ..lineTo(third.dx, third.dy)
      ..close();
    canvas.drawPath(
      field,
      Paint()
        ..color = colors.surface
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      field,
      Paint()
        ..color = colors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round,
    );

    final double half = radius * 0.17;
    void drawBase(Offset at, double fill) {
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(math.pi / 4);
      final Rect rect = Rect.fromCenter(
        center: Offset.zero,
        width: half * 2,
        height: half * 2,
      );
      final RRect rrect = RRect.fromRectAndRadius(
        rect,
        const Radius.circular(2),
      );
      if (fill > 0) {
        canvas.drawRRect(
          rrect,
          Paint()..color = colors.accent.withValues(alpha: fill),
        );
      }
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = colors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      canvas.restore();
    }

    drawBase(first, fills[0]);
    drawBase(second, fills[1]);
    drawBase(third, fills[2]);

    // Home: plato blanco (pentágono simple).
    final double h = half * 0.95;
    final Path plate = Path()
      ..moveTo(home.dx - h, home.dy - h * 0.9)
      ..lineTo(home.dx + h, home.dy - h * 0.9)
      ..lineTo(home.dx + h, home.dy + h * 0.1)
      ..lineTo(home.dx, home.dy + h)
      ..lineTo(home.dx - h, home.dy + h * 0.1)
      ..close();
    canvas.drawPath(plate, Paint()..color = colors.textPrimary);
  }

  @override
  bool shouldRepaint(_DiamondPainter old) =>
      old.colors != colors ||
      old.radius != radius ||
      old.center != center ||
      old.fills[0] != fills[0] ||
      old.fills[1] != fills[1] ||
      old.fills[2] != fills[2];
}
