import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';
import 'liq_pressable.dart';

/// Opción de un [LiqSelectorOpciones].
@immutable
class LiqOpcion<T> {
  const LiqOpcion({required this.valor, required this.etiqueta});

  final T valor;
  final String etiqueta;
}

/// Selector de una opción entre varias, en forma de chips de 48 dp de alto.
///
/// Es un `FormField`: se valida con `Form.validate()` y reserva el espacio del
/// error. Más rápido y más cómodo con una mano que un menú desplegable cuando
/// las opciones son pocas.
class LiqSelectorOpciones<T> extends FormField<T> {
  LiqSelectorOpciones({
    super.key,
    required String etiqueta,
    required List<LiqOpcion<T>> opciones,
    super.initialValue,
    super.validator,
    super.autovalidateMode,
    ValueChanged<T>? onChanged,
  }) : super(
         builder: (FormFieldState<T> estado) {
           final BuildContext context = estado.context;
           final LiqTokens tokens = context.liq;
           return Semantics(
             container: true,
             label: etiqueta,
             child: Column(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: <Widget>[
                 ExcludeSemantics(
                   child: Text(
                     etiqueta.toUpperCase(),
                     style: tokens.text.caption,
                   ),
                 ),
                 SizedBox(height: tokens.space.s8),
                 Wrap(
                   spacing: tokens.space.s8,
                   runSpacing: tokens.space.s8,
                   children: <Widget>[
                     for (final LiqOpcion<T> opcion in opciones)
                       _ChipOpcion(
                         etiqueta: opcion.etiqueta,
                         seleccionada: estado.value == opcion.valor,
                         onPressed: () {
                           estado.didChange(opcion.valor);
                           onChanged?.call(opcion.valor);
                         },
                       ),
                   ],
                 ),
                 // Línea reservada para el error, como en LiqTextField.
                 Padding(
                   padding: EdgeInsets.only(
                     top: tokens.space.s8,
                     left: tokens.space.s4,
                   ),
                   child: Semantics(
                     container: true,
                     liveRegion: true,
                     child: Text(
                       estado.errorText ?? ' ',
                       style: tokens.text.bodySmall.copyWith(
                         color: tokens.colors.dangerOnTint,
                       ),
                     ),
                   ),
                 ),
               ],
             ),
           );
         },
       );
}

class _ChipOpcion extends StatelessWidget {
  const _ChipOpcion({
    required this.etiqueta,
    required this.seleccionada,
    required this.onPressed,
  });

  final String etiqueta;
  final bool seleccionada;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final BorderRadius radius = tokens.radius.all(tokens.radius.md);

    return LiqPressable(
      selected: seleccionada,
      onPressed: onPressed,
      borderRadius: radius,
      pressScale: 0.96,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: seleccionada ? tokens.colors.accent : tokens.colors.surfaceAlt,
          borderRadius: radius,
          border: seleccionada ? null : Border.all(color: tokens.colors.border),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: tokens.minTapTarget),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: tokens.space.s16),
            child: Center(
              widthFactor: 1,
              child: Text(
                etiqueta,
                style: tokens.text.label.copyWith(
                  color: seleccionada
                      ? tokens.colors.onAccent
                      : tokens.colors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
