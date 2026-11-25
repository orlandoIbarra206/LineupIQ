import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens/liq_tokens.dart';
import 'liq_haptica.dart';

/// Única superficie de interacción de LineupIQ (reemplaza la tinta de Material).
///
/// Pulsación = escala ligera (+ háptica opcional). Respeta "reducir movimiento",
/// garantiza el área táctil mínima y muestra un anillo de foco con teclado.
class LiqPressable extends StatefulWidget {
  const LiqPressable({
    super.key,
    required this.child,
    this.onPressed,
    this.semanticLabel,
    this.selected,
    this.toggled,
    this.pressScale = 0.975,
    this.borderRadius,
    this.haptic = false,
    this.minSize,
  });

  final Widget child;
  final VoidCallback? onPressed;

  /// Texto que lee el lector de pantalla. Si es nulo se usa el del hijo.
  final String? semanticLabel;

  /// Estado "seleccionado" para pestañas, segmentos y resultados.
  final bool? selected;

  /// Estado "encendido" de un interruptor. Con él el lector de pantalla anuncia
  /// el control como interruptor ("activado" o "desactivado") y no como botón.
  final bool? toggled;
  final double pressScale;
  final BorderRadius? borderRadius;
  final bool haptic;

  /// Tamaño mínimo del área táctil. Por omisión, 48 × 48.
  final Size? minSize;

  @override
  State<LiqPressable> createState() => _LiqPressableState();
}

class _LiqPressableState extends State<LiqPressable> {
  bool _pressed = false;
  bool _focused = false;

  bool get _interactive => widget.onPressed != null;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  void _activate() {
    if (!_interactive) return;
    if (widget.haptic && LiqHaptica.activaDe(context)) {
      unawaited(HapticFeedback.selectionClick().catchError((Object _) {}));
    }
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bool pressed = _pressed && _interactive;
    final double min = tokens.minTapTarget;
    final Size minSize = widget.minSize ?? Size(min, min);

    Widget content = AnimatedScale(
      scale: pressed ? widget.pressScale : 1,
      duration: reduceMotion ? Duration.zero : tokens.motion.press,
      curve: Curves.easeOutCubic,
      child: widget.child,
    );

    if (_focused) {
      content = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          border: Border.all(color: tokens.colors.accent, width: 2),
        ),
        child: content,
      );
    }

    content = ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minSize.width,
        minHeight: minSize.height,
      ),
      child: Center(widthFactor: 1, heightFactor: 1, child: content),
    );

    if (!_interactive) {
      content = Opacity(opacity: tokens.disabledOpacity, child: content);
    }

    return Semantics(
      // Cada control es su propio nodo: sin `container`, varios botones
      // vecinos se fusionan y el lector de pantalla los anuncia como uno solo.
      container: true,
      button: widget.toggled == null,
      enabled: _interactive,
      selected: widget.selected,
      toggled: widget.toggled,
      label: widget.semanticLabel,
      onTap: _interactive ? _activate : null,
      child: FocusableActionDetector(
        enabled: _interactive,
        onShowFocusHighlight: (bool value) => setState(() => _focused = value),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (ActivateIntent _) {
              _activate();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: _interactive ? (_) => _setPressed(true) : null,
          onTapUp: _interactive ? (_) => _setPressed(false) : null,
          onTapCancel: _interactive ? () => _setPressed(false) : null,
          onTap: _interactive ? _activate : null,
          child: content,
        ),
      ),
    );
  }
}
