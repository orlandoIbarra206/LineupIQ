import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/data/abrir_base_de_datos.dart';
import '../core/data/base_de_datos.dart';
import '../core/data/repositorio_equipo_drift.dart';
import '../core/data/repositorio_evento_drift.dart';
import '../core/data/repositorio_juego_drift.dart';
import '../core/data/repositorio_jugador_drift.dart';
import '../core/data/repositorio_preferencia_drift.dart';
import '../core/data/repositorio_temporada_drift.dart';
import '../core/data/servicio_compartir_share_plus.dart';
import '../core/domain/entidades.dart';
import '../core/domain/repositorios.dart';
import '../core/domain/servicios.dart';

/// Proveedores raíz: la base de datos y los repositorios.
///
/// Las pruebas sustituyen [baseDeDatosProvider] por una base en memoria; el
/// resto de la aplicación solo conoce las interfaces de `core/domain`.

final baseDeDatosProvider = Provider<BaseDeDatos>((Ref ref) {
  final BaseDeDatos db = abrirBaseDeDatos();
  ref.onDispose(db.close);
  return db;
});

final idGeneradorProvider = Provider<IdGenerador>((Ref ref) {
  const Uuid uuid = Uuid();
  return () => uuid.v4();
});

final relojProvider = Provider<Reloj>((Ref ref) => DateTime.now);

final equipoRepositorioProvider = Provider<EquipoRepositorio>(
  (Ref ref) => RepositorioEquipoDrift(
    ref.watch(baseDeDatosProvider),
    ref.watch(idGeneradorProvider),
    ref.watch(relojProvider),
  ),
);

final jugadorRepositorioProvider = Provider<JugadorRepositorio>(
  (Ref ref) => RepositorioJugadorDrift(
    ref.watch(baseDeDatosProvider),
    ref.watch(idGeneradorProvider),
    ref.watch(relojProvider),
  ),
);

final juegoRepositorioProvider = Provider<JuegoRepositorio>(
  (Ref ref) => RepositorioJuegoDrift(
    ref.watch(baseDeDatosProvider),
    ref.watch(idGeneradorProvider),
    ref.watch(relojProvider),
  ),
);

final temporadaRepositorioProvider = Provider<TemporadaRepositorio>(
  (Ref ref) => RepositorioTemporadaDrift(
    ref.watch(baseDeDatosProvider),
    ref.watch(idGeneradorProvider),
    ref.watch(relojProvider),
  ),
);

final eventoRepositorioProvider = Provider<EventoRepositorio>(
  (Ref ref) => RepositorioEventoDrift(
    ref.watch(baseDeDatosProvider),
    ref.watch(idGeneradorProvider),
    ref.watch(relojProvider),
  ),
);

final preferenciaRepositorioProvider = Provider<PreferenciaRepositorio>(
  (Ref ref) => RepositorioPreferenciaDrift(
    ref.watch(baseDeDatosProvider),
    ref.watch(relojProvider),
  ),
);

/// El menú de compartir del sistema. Las pruebas lo sustituyen por uno falso.
final servicioCompartirProvider = Provider<ServicioCompartir>(
  (Ref ref) => const ServicioCompartirSharePlus(),
);

/// El equipo activo, o `null` si todavía no se creó ninguno.
final equipoActivoProvider = StreamProvider<Equipo?>(
  (Ref ref) => ref.watch(equipoRepositorioProvider).observarActivo(),
);
