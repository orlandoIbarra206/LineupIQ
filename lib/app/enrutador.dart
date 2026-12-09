import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/domain/acceso.dart';
import '../design_system/gallery/component_gallery.dart';
import '../features/ajustes/presentation/ajustes_pantalla.dart';
import '../features/ajustes/presentation/equipo_ajustes_pantalla.dart';
import '../features/ajustes/presentation/seguridad_pantalla.dart';
import '../features/auth/presentation/bloqueo_pantalla.dart';
import '../features/auth/presentation/codigo_recuperacion_pantalla.dart';
import '../features/auth/presentation/crear_cuenta_pantalla.dart';
import '../features/auth/presentation/recuperar_pantalla.dart';
import '../features/captura/presentation/captura_pantalla.dart';
import '../features/datos/presentation/datos_pantalla.dart';
import '../features/equipo/presentation/equipo_pantalla.dart';
import '../features/equipo/presentation/jugador_formulario_pantalla.dart';
import '../features/equipo/presentation/jugador_perfil_pantalla.dart';
import '../features/exportar/presentation/exportar_pantalla.dart';
import '../features/estadisticas/presentation/estadisticas_pantalla.dart';
import '../features/inicio/presentation/inicio_pantalla.dart';
import '../features/juegos/presentation/asistencia_pantalla.dart';
import '../features/juegos/presentation/juego_detalle_pantalla.dart';
import '../features/juegos/presentation/juego_formulario_pantalla.dart';
import '../features/juegos/presentation/juegos_pantalla.dart';
import '../features/juegos/presentation/orden_al_bat_pantalla.dart';
import '../features/juegos/presentation/planificacion_args.dart';
import '../features/lineup/presentation/lineup_pantalla.dart';
import '../features/nube/presentation/recuperar_nube_pantalla.dart';
import 'estructura_con_navegacion.dart';
import 'pantallas_de_sistema.dart';
import 'proveedores.dart';
import 'rutas.dart';

/// Las pantallas por las que se pasa antes de usar la app. Al desviar a la
/// persona hacia una de ellas no se recuerda dónde estaba.
bool _esPantallaDeAcceso(String ruta) =>
    ruta == Rutas.cargando ||
    ruta == Rutas.error ||
    ruta == Rutas.bienvenida ||
    ruta == Rutas.bloqueo ||
    ruta == Rutas.recuperar ||
    ruta == Rutas.codigo;

/// Decide a dónde ir según el estado de los datos y de la cuenta:
///
/// - leyendo la cuenta → pantalla de carga (o de error si falló);
/// - cuenta bloqueada → pedir la contraseña (o recuperar la cuenta con el
///   código); al abrirla se vuelve a [retorno], la pantalla donde se estaba.
///   Aquí la base de datos cifrada todavía no se abrió, así que no se espera;
/// - abriendo la base de datos → pantalla de carga;
/// - la base falló → pantalla de error con reintento;
/// - sin cuenta → crear la cuenta (y el equipo si tampoco hay);
/// - sesión abierta con un código de recuperación por mostrar → mostrarlo, y
///   no se sale de ahí hasta que se confirme que se guardó;
/// - sesión abierta y sin equipo → crear el equipo;
/// - sesión abierta y con equipo → las pestañas. Al terminar el primer uso se
///   aterriza en Equipo, que guía a agregar jugadores.
String? redirigir(
  AsyncValue<Object?> equipo,
  AsyncValue<EstadoAcceso> acceso,
  String ruta, {
  bool codigoPendiente = false,
  String? retorno,
}) {
  if (kDebugMode && ruta == Rutas.galeria) return null;

  // Primero la cuenta: con la app bloqueada la base de datos (cifrada) todavía
  // no se abrió y no hay equipo que esperar.
  if (!acceso.hasValue) {
    final String destino = acceso.hasError ? Rutas.error : Rutas.cargando;
    return ruta == destino ? null : destino;
  }

  final EstadoAcceso estado = acceso.requireValue;
  if (estado is Bloqueada) {
    return ruta == Rutas.bloqueo || ruta == Rutas.recuperar
        ? null
        : Rutas.bloqueo;
  }
  if (!equipo.hasValue) {
    final String destino = equipo.hasError ? Rutas.error : Rutas.cargando;
    return ruta == destino ? null : destino;
  }
  if (estado is SinCuenta) {
    return ruta == Rutas.bienvenida ? null : Rutas.bienvenida;
  }
  // Desde aquí la sesión está abierta.
  if (codigoPendiente) return ruta == Rutas.codigo ? null : Rutas.codigo;
  if (equipo.value == null) {
    return ruta == Rutas.bienvenida ? null : Rutas.bienvenida;
  }
  if (ruta == Rutas.bienvenida) return Rutas.equipo;
  if (ruta == Rutas.codigo) return retorno ?? Rutas.equipo;
  if (ruta == Rutas.bloqueo || ruta == Rutas.recuperar) {
    return retorno ?? Rutas.inicio;
  }
  if (ruta == Rutas.cargando || ruta == Rutas.error) {
    return retorno ?? Rutas.inicio;
  }
  return null;
}

final enrutadorProvider = Provider<GoRouter>((Ref ref) {
  final ValueNotifier<int> cambios = ValueNotifier<int>(0);
  ref.onDispose(cambios.dispose);
  ref.listen(equipoActivoProvider, (_, _) => cambios.value++);
  ref.listen(accesoProvider, (_, _) => cambios.value++);
  ref.listen(codigoPendienteProvider, (_, _) => cambios.value++);

  // Dónde estaba la persona cuando la app se bloqueó (o apareció el código de
  // recuperación), para devolverla ahí al terminar.
  String? ubicacionPrevia;
  GoRouter? actual;

  // Las pantallas de formulario se abren sobre las pestañas, sin barra inferior.
  final GlobalKey<NavigatorState> raiz = GlobalKey<NavigatorState>(
    debugLabel: 'raiz',
  );

  final GoRouter router = GoRouter(
    navigatorKey: raiz,
    initialLocation: Rutas.inicio,
    refreshListenable: cambios,
    redirect: (BuildContext context, GoRouterState state) {
      final String? destino = redirigir(
        ref.read(equipoActivoProvider),
        ref.read(accesoProvider),
        state.matchedLocation,
        codigoPendiente: ref.read(codigoPendienteProvider) != null,
        retorno: ubicacionPrevia,
      );
      if (destino == Rutas.bloqueo || destino == Rutas.codigo) {
        // Cuando el aviso viene de un cambio de la cuenta (no de una
        // navegación), `state` solo trae la pestaña de base y no las pantallas
        // abiertas encima (Ajustes, la captura): la ubicación de verdad es la
        // última de la pila.
        final List<RouteMatchBase>? pila =
            actual?.routerDelegate.currentConfiguration.matches;
        final String donde = pila != null && pila.isNotEmpty
            ? pila.last.matchedLocation
            : state.uri.toString();
        if (!_esPantallaDeAcceso(donde)) ubicacionPrevia = donde;
      }
      return destino;
    },
    routes: <RouteBase>[
      GoRoute(
        path: Rutas.cargando,
        builder: (_, _) => const CargandoPantalla(),
      ),
      GoRoute(path: Rutas.error, builder: (_, _) => const ErrorDatosPantalla()),
      GoRoute(
        path: Rutas.bienvenida,
        builder: (_, _) => const CrearCuentaPantalla(),
      ),
      GoRoute(path: Rutas.bloqueo, builder: (_, _) => const BloqueoPantalla()),
      GoRoute(
        path: Rutas.recuperar,
        // Con cuenta en la nube se recupera por correo; sin ella, con el código.
        builder: (_, _) => Consumer(
          builder: (BuildContext context, WidgetRef ref, _) {
            final String? correo = ref.watch(correoVinculadoProvider).value;
            return correo == null
                ? const RecuperarPantalla()
                : RecuperarNubePantalla(correo: correo);
          },
        ),
      ),
      GoRoute(
        path: Rutas.codigo,
        builder: (_, _) => const CodigoRecuperacionPantalla(),
      ),
      GoRoute(
        path: Rutas.ajustes,
        builder: (_, _) => const AjustesPantalla(),
        routes: <RouteBase>[
          GoRoute(
            path: 'equipo',
            builder: (_, _) => const EquipoAjustesPantalla(),
          ),
          GoRoute(
            path: 'seguridad',
            builder: (_, _) => const SeguridadPantalla(),
          ),
          GoRoute(path: 'datos', builder: (_, _) => const DatosPantalla()),
        ],
      ),
      if (kDebugMode)
        GoRoute(
          path: Rutas.galeria,
          builder: (_, _) => const ComponentGallery(),
        ),
      // Pantallas de apoyo del formulario de juego: reciben su borrador por
      // `extra`. Sin él (por ejemplo, tras restaurar la app) se vuelve a Juegos.
      GoRoute(
        path: Rutas.asistencia,
        redirect: (_, GoRouterState state) =>
            state.extra is AsistenciaArgs ? null : Rutas.juegos,
        builder: (_, GoRouterState state) =>
            AsistenciaPantalla(args: state.extra! as AsistenciaArgs),
      ),
      GoRoute(
        path: Rutas.ordenAlBat,
        redirect: (_, GoRouterState state) =>
            state.extra is OrdenArgs ? null : Rutas.juegos,
        builder: (_, GoRouterState state) =>
            OrdenAlBatPantalla(args: state.extra! as OrdenArgs),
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
                routes: <RouteBase>[
                  // 'nuevo' va antes que ':id' para que no se tome como un id.
                  GoRoute(
                    path: 'nuevo',
                    parentNavigatorKey: raiz,
                    builder: (_, _) => const JuegoFormularioPantalla(),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: raiz,
                    builder: (_, GoRouterState state) => JuegoDetallePantalla(
                      juegoId: state.pathParameters['id']!,
                    ),
                    routes: <RouteBase>[
                      GoRoute(
                        path: 'captura',
                        parentNavigatorKey: raiz,
                        builder: (_, GoRouterState state) => CapturaPantalla(
                          juegoId: state.pathParameters['id']!,
                        ),
                      ),
                      GoRoute(
                        path: 'editar',
                        parentNavigatorKey: raiz,
                        builder: (_, GoRouterState state) =>
                            JuegoFormularioPantalla(
                              juegoId: state.pathParameters['id'],
                            ),
                      ),
                    ],
                  ),
                ],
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
                  // 'nuevo' va antes que ':id' para que no se tome como un id.
                  GoRoute(
                    path: 'jugador/:id',
                    parentNavigatorKey: raiz,
                    builder: (_, GoRouterState state) => JugadorPerfilPantalla(
                      jugadorId: state.pathParameters['id']!,
                    ),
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
                routes: <RouteBase>[
                  GoRoute(
                    path: 'exportar/:juegoId',
                    parentNavigatorKey: raiz,
                    builder: (_, GoRouterState state) => ExportarPantalla(
                      juegoId: state.pathParameters['juegoId']!,
                    ),
                  ),
                ],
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
  actual = router;
  ref.onDispose(router.dispose);
  return router;
});
