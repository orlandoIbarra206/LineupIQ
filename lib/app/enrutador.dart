import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design_system/gallery/component_gallery.dart';
import '../features/equipo/presentation/bienvenida_pantalla.dart';
import '../features/equipo/presentation/equipo_pantalla.dart';
import '../features/estadisticas/presentation/estadisticas_pantalla.dart';
import '../features/inicio/presentation/inicio_pantalla.dart';
import '../features/juegos/presentation/juegos_pantalla.dart';
import '../features/lineup/presentation/lineup_pantalla.dart';
import 'estructura_con_navegacion.dart';
import 'pantallas_de_sistema.dart';
import 'proveedores.dart';

/// Rutas de la aplicación.
abstract final class Rutas {
  static const String cargando = '/cargando';
  static const String error = '/error';
  static const String bienvenida = '/bienvenida';
  static const String inicio = '/inicio';
  static const String juegos = '/juegos';
  static const String equipo = '/equipo';
  static const String stats = '/stats';
  static const String lineup = '/lineup';

  /// Catálogo del sistema de diseño. Solo existe en modo debug.
  static const String galeria = '/galeria';
}

/// Decide a dónde ir según el estado de los datos:
///
/// - abriendo la base de datos → pantalla de carga;
/// - la base falló → pantalla de error con reintento;
/// - sin equipo creado → primer uso;
/// - con equipo → las pestañas (y nunca el primer uso ni la carga).
String? redirigir(AsyncValue<Object?> equipo, String ruta) {
  if (kDebugMode && ruta == Rutas.galeria) return null;

  if (!equipo.hasValue) {
    final String destino = equipo.hasError ? Rutas.error : Rutas.cargando;
    return ruta == destino ? null : destino;
  }
  if (equipo.value == null) {
    return ruta == Rutas.bienvenida ? null : Rutas.bienvenida;
  }
  const Set<String> soloSinEquipo = <String>{
    Rutas.cargando,
    Rutas.error,
    Rutas.bienvenida,
  };
  return soloSinEquipo.contains(ruta) ? Rutas.inicio : null;
}

final enrutadorProvider = Provider<GoRouter>((Ref ref) {
  final ValueNotifier<int> cambios = ValueNotifier<int>(0);
  ref.onDispose(cambios.dispose);
  ref.listen(equipoActivoProvider, (_, _) => cambios.value++);

  final GoRouter router = GoRouter(
    initialLocation: Rutas.inicio,
    refreshListenable: cambios,
    redirect: (BuildContext context, GoRouterState state) =>
        redirigir(ref.read(equipoActivoProvider), state.matchedLocation),
    routes: <RouteBase>[
      GoRoute(
        path: Rutas.cargando,
        builder: (_, _) => const CargandoPantalla(),
      ),
      GoRoute(path: Rutas.error, builder: (_, _) => const ErrorDatosPantalla()),
      GoRoute(
        path: Rutas.bienvenida,
        builder: (_, _) => const BienvenidaPantalla(),
      ),
      if (kDebugMode)
        GoRoute(
          path: Rutas.galeria,
          builder: (_, _) => const ComponentGallery(),
        ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, StatefulNavigationShell shell) =>
            EstructuraConNavegacion(shell: shell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: Rutas.inicio,
                builder: (_, _) => const InicioPantalla(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: Rutas.juegos,
                builder: (_, _) => const JuegosPantalla(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: Rutas.equipo,
                builder: (_, _) => const EquipoPantalla(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: Rutas.stats,
                builder: (_, _) => const EstadisticasPantalla(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: Rutas.lineup,
                builder: (_, _) => const LineupPantalla(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
