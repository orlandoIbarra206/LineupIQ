import 'package:flutter/material.dart';

import 'liq_colors.dart';
import 'liq_metrics.dart';
import 'liq_typography.dart';

/// Única fuente de tokens en tiempo de ejecución.
///
/// Se monta una vez en `ThemeData.extensions` y se lee con `context.liq`.
/// Ningún widget importa colores, radios ni estilos por otra vía.
@immutable
class LiqTokens extends ThemeExtension<LiqTokens> {
  const LiqTokens({
    required this.colors,
    required this.text,
    this.space = const LiqSpacing(),
    this.radius = const LiqRadius(),
    this.motion = const LiqMotion(),
    this.disabledOpacity = 0.4,
    this.minTapTarget = 48,
  });

  final LiqColors colors;
  final LiqTextStyles text;
  final LiqSpacing space;
  final LiqRadius radius;
  final LiqMotion motion;

  /// Opacidad de un control deshabilitado. No está en la página de tokens
  /// entregada; valor provisional, por confirmar.
  final double disabledOpacity;

  /// Área táctil mínima en dp (documento maestro, 9.8).
  final double minTapTarget;

  static final LiqTokens dark = LiqTokens(
    colors: LiqColors.dark,
    text: LiqTextStyles.from(LiqColors.dark),
  );

  static LiqTokens of(BuildContext context) {
    final LiqTokens? tokens = Theme.of(context).extension<LiqTokens>();
    assert(tokens != null, 'LiqTokens no está en ThemeData.extensions');
    return tokens!;
  }

  @override
  LiqTokens copyWith({
    LiqColors? colors,
    LiqTextStyles? text,
    LiqSpacing? space,
    LiqRadius? radius,
    LiqMotion? motion,
    double? disabledOpacity,
    double? minTapTarget,
  }) {
    return LiqTokens(
      colors: colors ?? this.colors,
      text: text ?? this.text,
      space: space ?? this.space,
      radius: radius ?? this.radius,
      motion: motion ?? this.motion,
      disabledOpacity: disabledOpacity ?? this.disabledOpacity,
      minTapTarget: minTapTarget ?? this.minTapTarget,
    );
  }

  @override
  LiqTokens lerp(ThemeExtension<LiqTokens>? other, double t) {
    if (other is! LiqTokens) return this;
    return LiqTokens(
      colors: LiqColors.lerp(colors, other.colors, t),
      text: t < 0.5 ? text : other.text,
      space: space,
      radius: radius,
      motion: motion,
      disabledOpacity: disabledOpacity,
      minTapTarget: minTapTarget,
    );
  }
}

extension LiqTokensContext on BuildContext {
  LiqTokens get liq => LiqTokens.of(this);
}
