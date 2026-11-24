import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens/liq_tokens.dart';

/// Campo de texto de LineupIQ: superficie `surface`, borde de 1 px, radio md;
/// borde de acento de 2 px al enfocar y mensaje de error en color de peligro.
class LiqTextField extends StatelessWidget {
  const LiqTextField({
    super.key,
    required this.label,
    required this.controller,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.keyboardType,
    this.autofocus = false,
    this.maxLength,
  });

  final String label;
  final TextEditingController controller;

  /// Mensaje de error ya traducido. Nulo = sin error.
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final TextInputType? keyboardType;
  final bool autofocus;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final BorderRadius radius = tokens.radius.all(tokens.radius.md);

    OutlineInputBorder borde(Color color, double ancho) => OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: color, width: ancho),
    );

    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: textInputAction,
      keyboardType: keyboardType,
      autofocus: autofocus,
      maxLength: maxLength,
      maxLengthEnforcement: MaxLengthEnforcement.none,
      cursorColor: tokens.colors.accent,
      style: tokens.text.body,
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        counterText: '',
        filled: true,
        fillColor: tokens.colors.surface,
        labelStyle: tokens.text.bodySmall,
        floatingLabelStyle: tokens.text.bodySmall.copyWith(
          color: tokens.colors.textMuted,
        ),
        errorStyle: tokens.text.bodySmall.copyWith(
          color: tokens.colors.dangerOnTint,
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: tokens.space.s16,
          vertical: tokens.space.s16,
        ),
        border: borde(tokens.colors.border, 1),
        enabledBorder: borde(tokens.colors.border, 1),
        focusedBorder: borde(tokens.colors.accent, 2),
        errorBorder: borde(tokens.colors.dangerOnTint, 1),
        focusedErrorBorder: borde(tokens.colors.dangerOnTint, 2),
      ),
    );
  }
}
