import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens/liq_tokens.dart';

/// Campo de texto de LineupIQ para usar dentro de un `Form`.
///
/// Superficie `surface`, borde de 1 px, radio md; borde de acento de 2 px al
/// enfocar y mensaje de error en color de peligro. Reserva una línea para el
/// error, así el formulario no salta cuando aparece.
///
/// Es un `TextFormField`: participa en `FormState.validate()`. Para errores
/// que vienen de fuera del formulario (por ejemplo, de guardar), usa
/// [forceErrorText].
class LiqTextField extends StatelessWidget {
  const LiqTextField({
    super.key,
    required this.label,
    required this.controller,
    this.focusNode,
    this.validator,
    this.forceErrorText,
    this.autovalidateMode,
    this.onChanged,
    this.onFieldSubmitted,
    this.textInputAction,
    this.keyboardType,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.autofocus = false,
    this.obscureText = false,
    this.autofillHints,
    this.ayuda,
    this.suffix,
    this.autocorrect = true,
    this.enableSuggestions = true,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final FormFieldValidator<String>? validator;

  /// Error ya traducido que se muestra aunque `validator` no lo detecte.
  final String? forceErrorText;
  final AutovalidateMode? autovalidateMode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final TextInputAction? textInputAction;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final bool autofocus;

  /// Oculta lo que se escribe (contraseñas).
  final bool obscureText;

  /// Qué es el campo para el autocompletado del sistema (por ejemplo, el
  /// correo). Sin esto el sistema no ofrece nada.
  final Iterable<String>? autofillHints;

  /// Texto de ayuda bajo el campo. Mientras haya un error se muestra el error
  /// en su lugar. Sin él se reserva una línea vacía.
  final String? ayuda;

  /// Control a la derecha dentro del campo (por ejemplo, mostrar u ocultar una
  /// contraseña).
  final Widget? suffix;

  /// Corrector y sugerencias del teclado. Se apagan en los datos que no son
  /// texto corriente (contraseñas, códigos): el teclado no debe aprenderlos.
  final bool autocorrect;
  final bool enableSuggestions;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final BorderRadius radius = tokens.radius.all(tokens.radius.md);

    OutlineInputBorder borde(Color color, double ancho) => OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: color, width: ancho),
    );

    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      validator: validator,
      forceErrorText: forceErrorText,
      autovalidateMode: autovalidateMode,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      textInputAction: textInputAction,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textCapitalization: textCapitalization,
      autofocus: autofocus,
      obscureText: obscureText,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
      autofillHints: autofillHints,
      cursorColor: tokens.colors.accent,
      style: tokens.text.body,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: suffix,
        // Reserva la línea del error para que no reacomode el formulario.
        helperText: ayuda ?? ' ',
        helperMaxLines: 3,
        helperStyle: tokens.text.bodySmall,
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
