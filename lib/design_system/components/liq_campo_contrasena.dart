import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_pressable.dart';
import 'liq_text_field.dart';

/// Campo de contraseña: oculta lo que se escribe y tiene un ojo para verlo, así
/// se puede comprobar lo que se tecleó sin un segundo campo de confirmación.
///
/// Apaga el corrector y las sugerencias del teclado y no declara sugerencias de
/// autocompletado, para que ni el teclado ni el sistema aprendan o guarden lo
/// que se escribe.
class LiqCampoContrasena extends StatefulWidget {
  const LiqCampoContrasena({
    super.key,
    required this.label,
    required this.controller,
    required this.etiquetaMostrar,
    required this.etiquetaOcultar,
    this.focusNode,
    this.validator,
    this.forceErrorText,
    this.autovalidateMode,
    this.onChanged,
    this.onFieldSubmitted,
    this.textInputAction,
    this.ayuda,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController controller;

  /// Lo que lee el lector de pantalla en el botón del ojo cuando la contraseña
  /// está oculta ("Mostrar contraseña") y cuando se ve ("Ocultar contraseña").
  final String etiquetaMostrar;
  final String etiquetaOcultar;
  final FocusNode? focusNode;
  final FormFieldValidator<String>? validator;
  final String? forceErrorText;
  final AutovalidateMode? autovalidateMode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final TextInputAction? textInputAction;
  final String? ayuda;
  final bool autofocus;

  @override
  State<LiqCampoContrasena> createState() => _LiqCampoContrasenaState();
}

class _LiqCampoContrasenaState extends State<LiqCampoContrasena> {
  bool _oculta = true;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;

    return LiqTextField(
      label: widget.label,
      controller: widget.controller,
      focusNode: widget.focusNode,
      validator: widget.validator,
      forceErrorText: widget.forceErrorText,
      autovalidateMode: widget.autovalidateMode,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      textInputAction: widget.textInputAction,
      ayuda: widget.ayuda,
      autofocus: widget.autofocus,
      obscureText: _oculta,
      keyboardType: TextInputType.visiblePassword,
      autocorrect: false,
      enableSuggestions: false,
      suffix: LiqPressable(
        semanticLabel: _oculta
            ? widget.etiquetaMostrar
            : widget.etiquetaOcultar,
        onPressed: () => setState(() => _oculta = !_oculta),
        borderRadius: tokens.radius.all(tokens.radius.pill),
        child: Icon(
          _oculta ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: 22,
          color: tokens.colors.textMuted,
        ),
      ),
    );
  }
}
