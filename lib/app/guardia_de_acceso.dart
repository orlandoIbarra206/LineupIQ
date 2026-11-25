import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/domain/acceso.dart';
import '../core/l10n/l10n.dart';
import '../design_system/design_system.dart';
import '../features/ajustes/presentation/ajustes_providers.dart';
import 'proveedores.dart';

/// Vigila cuándo la app sale de pantalla, y hace dos cosas con eso:
///
/// 1. **Bloqueo automático.** Si la sesión estaba abierta y la app estuvo fuera
///    de pantalla el tiempo elegido en Ajustes (0 = siempre), la cierra: al
///    volver hay que escribir la contraseña. La hora de salida solo vive en
///    memoria.
/// 2. **Cubierta de privacidad.** Mientras la app no está en primer plano (el
///    selector de apps recientes, una llamada, el menú de compartir) tapa todo
///    con la marca, para que nadie vea las estadísticas en la vista previa. En
///    Android la vista previa la tapa además `MainActivity`, que es lo que
///    funciona de verdad allí; esta cubierta es la de iOS y la de respaldo.
class GuardiaDeAcceso extends ConsumerStatefulWidget {
  const GuardiaDeAcceso({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<GuardiaDeAcceso> createState() => _GuardiaDeAccesoState();
}

class _GuardiaDeAccesoState extends ConsumerState<GuardiaDeAcceso>
    with WidgetsBindingObserver {
  /// Cuándo salió la app de pantalla (`hidden` o `paused`), o `null` si está
  /// en primer plano.
  DateTime? _salida;
  bool _cubierta = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    switch (estado) {
      case AppLifecycleState.resumed:
        _alVolver();
        setState(() => _cubierta = false);
      case AppLifecycleState.inactive:
        setState(() => _cubierta = true);
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _salida ??= ref.read(relojProvider)();
        setState(() => _cubierta = true);
      case AppLifecycleState.detached:
        break;
    }
  }

  void _alVolver() {
    final DateTime? salida = _salida;
    _salida = null;
    if (salida == null) return;
    if (ref.read(accesoProvider).value is! Abierta) return;
    final int minutos =
        ref.read(bloqueoMinutosProvider).value ?? bloqueoPorOmision;
    final Duration fuera = ref.read(relojProvider)().difference(salida);
    if (fuera >= Duration(minutes: minutos)) {
      ref.read(autenticacionRepositorioProvider).cerrarSesion();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Sin cuenta todavía no hay nada que tapar.
    final bool hayCuenta = ref.watch(accesoProvider).value is! SinCuenta;
    // Se vigila desde el arranque: así el tiempo elegido en Ajustes ya está
    // leído cuando la app vuelve de segundo plano, y no vale la omisión hasta
    // abrir Ajustes.
    ref.watch(bloqueoMinutosProvider);

    return Stack(
      textDirection: TextDirection.ltr,
      children: <Widget>[
        widget.child,
        if (_cubierta && hayCuenta)
          const Positioned.fill(child: _CubiertaDePrivacidad()),
      ],
    );
  }
}

class _CubiertaDePrivacidad extends StatelessWidget {
  const _CubiertaDePrivacidad();

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;

    return Material(
      key: const ValueKey<String>('cubierta-privacidad'),
      color: tokens.colors.background,
      child: Center(
        child: Text(
          context.l10n.appNombre,
          style: tokens.text.h1.copyWith(color: tokens.colors.accent),
        ),
      ),
    );
  }
}
