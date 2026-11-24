import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design_system/gallery/component_gallery.dart';
import '../features/equipo/presentation/bienvenida_pantalla.dart';
import '../features/equipo/presentation/equipo_pantalla.dart';
import '../features/equipo/presentation/jugador_formulario_pantalla.dart';
import '../features/estadisticas/presentation/estadisticas_pantalla.dart';
import '../features/inicio/presentation/inicio_pantalla.dart';
import '../features/juegos/presentation/juegos_pantalla.dart';
import '../features/lineup/presentation/lineup_pantalla.dart';
import 'estructura_con_navegacion.dart';
import 'pantallas_de_sistema.dart';
import 'proveedores.dart';
import 'rutas.dart';

/// Decide a dónde ir según el estado de los datos:
///
/// - abriendo la base de datos → pantalla de carga;
/// - la base falló → pantalla de error con reintento;
/// - sin equipo creado → primer uso;
/// - con equipo → las pestañas. Al terminar el primer uso se aterriza en
///   Equipo, que guía a agregar jugadores; en cualquier otro caso, en Inicio.
String? redirigir(AsyncValue<Object?> equipo, String ruta) {
  if (kDebugMode && ruta == Rutas.galeria) return null;

  if (!equipo.hasValue) {
    final String destino = equipo.hasError ? Rutas.error : Rutas.cargando;
    return ruta == destino ? null : destino;
  }
  if (equipo.value == null) {
    return ruta == Rutas.bienvenida ? null : Rutas.bienvenida;
  }
  if (ruta == Rutas.bienvenida) return Rutas.equipo;
  if (ruta == Rutas.cargando || ruta == Rutas.error) return Rutas.inicio;
  return null;
}

final enrutadorProvider = Provider<GoRouter>((Ref ref) {
  final ValueNotifier<int> cambios = ValueNotifier<int>(0);
  ref.onDispose(cambios.dispose);
  ref.listen(equipoActivoProvider, (_, _) => cambios.value++);

  // Las pantallas de formulario se abren sobre las pestañas, sin barra inferior.
  final GlobalKey<NavigatorState> raiz = GlobalKey<NavigatorState>(
    debugLabel: 'raiz',
  );

  final GoRouter router = GoRouter(
    navigatorKey: raiz,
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
                routes: <RouteBase>[
                  GoRoute(
                    path: 'jugador/nuevo',
                    parentNavigatorKey: raiz,
                    builder: (_, _) => const JugadorFormularioPantalla(),
                  ),
                  GoRoute(
                    path: 'jugador/:id/editar',
                    parentNavigatorKey: raiz,
                    builder: (_, GoRouterState state) =>
                        JugadorFormularioPantalla(
                          jugadorId: state.pathParameters['id'],
                        ),
                  ),
                ],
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
