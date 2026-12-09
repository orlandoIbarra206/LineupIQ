import 'dart:async';

import 'package:drift/drift.dart' show TableUpdate, TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/data/base_de_datos.dart';
import '../../../core/data/sincronizador.dart';
import '../../../core/domain/acceso.dart';
import '../../../core/domain/nube.dart';
import '../../../core/errors/falla.dart';

/// Cómo va la copia en la nube.
final class EstadoSincronizacion {
  const EstadoSincronizacion({this.enProceso = false, this.ultima, this.falla});

  final bool enProceso;

  /// La última vez que se subió bien (en esta ejecución de la app).
  final DateTime? ultima;
  final Falla? falla;
}

/// Sube los cambios a la nube solo, mientras haya sesión abierta y una cuenta de
/// la nube vinculada: al entrar y poco después de cada cambio en la base.
class SincronizacionViewModel extends Notifier<EstadoSincronizacion> {
  /// Deja que terminen las escrituras seguidas (una jugada toca varias filas).
  static const Duration _espera = Duration(seconds: 2);

  StreamSubscription<Set<TableUpdate>>? _cambios;
  Timer? _programada;
  bool _otraPendiente = false;

  @override
  EstadoSincronizacion build() {
    final bool abierta = ref.watch(accesoProvider).value is Abierta;
    final bool vinculada = ref.watch(correoVinculadoProvider).value != null;
    ref.onDispose(_detener);
    _detener();
    if (abierta && vinculada) {
      final Sincronizador sincronizador = ref.watch(sincronizadorProvider);
      final BaseDeDatos db = ref.watch(baseDeDatosProvider);
      _cambios = db
          .tableUpdates(TableUpdateQuery.onAllTables(sincronizador.tablas))
          .listen((_) => _programar(_espera));
      _programar(_espera);
    }
    return const EstadoSincronizacion();
  }

  void _programar(Duration espera) {
    _programada?.cancel();
    _programada = Timer(espera, ahora);
  }

  void _detener() {
    _programada?.cancel();
    _programada = null;
    unawaited(_cambios?.cancel());
    _cambios = null;
  }

  /// Sube lo pendiente ya.
  Future<void> ahora() async {
    if (state.enProceso) {
      _otraPendiente = true;
      return;
    }
    final CuentaNube nube = ref.read(cuentaNubeProvider);
    if (nube.correoActual == null) {
      state = EstadoSincronizacion(
        ultima: state.ultima,
        falla: const FallaNube(MotivoNube.sinSesion, 'Sin sesión en la nube'),
      );
      return;
    }
    final Sincronizador sincronizador = ref.read(sincronizadorProvider);
    final DateTime Function() reloj = ref.read(relojProvider);
    state = EstadoSincronizacion(enProceso: true, ultima: state.ultima);
    try {
      await sincronizador.subir();
      if (ref.mounted) state = EstadoSincronizacion(ultima: reloj());
    } on Object catch (e) {
      if (ref.mounted) {
        state = EstadoSincronizacion(
          ultima: state.ultima,
          falla: e is Falla ? e : FallaDatos('No se pudo sincronizar: $e'),
        );
      }
    }
    if (_otraPendiente && ref.mounted) {
      _otraPendiente = false;
      _programar(_espera);
    }
  }
}

final sincronizacionProvider =
    NotifierProvider<SincronizacionViewModel, EstadoSincronizacion>(
      SincronizacionViewModel.new,
    );
