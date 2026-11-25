import 'package:flutter/widgets.dart';

/// Enciende o apaga la vibración leve de los controles que la piden
/// (`LiqPressable.haptic`). Va una vez por encima de la app; sin ella la
/// vibración está encendida.
class LiqHaptica extends InheritedWidget {
  const LiqHaptica({super.key, required this.activa, required super.child});

  final bool activa;

  /// `true` si la vibración está encendida para [context].
  static bool activaDe(BuildContext context) =>
      context.getInheritedWidgetOfExactType<LiqHaptica>()?.activa ?? true;

  @override
  bool updateShouldNotify(LiqHaptica oldWidget) => activa != oldWidget.activa;
}
