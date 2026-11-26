import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/data/convertidores.dart';

/// Clave donde se guarda cuándo se hizo el último respaldo (milisegundos desde
/// 1970, UTC). Vive en la base de datos: cuenta como un dato más del equipo y
/// viaja dentro de los respaldos.
const String clavePreferenciaUltimoRespaldo = 'datos.ultimo_respaldo';

/// Cuándo se hizo el último respaldo, o `null` si nunca.
final ultimoRespaldoProvider = StreamProvider<DateTime?>(
  (Ref ref) => ref
      .watch(preferenciaRepositorioProvider)
      .observar(clavePreferenciaUltimoRespaldo)
      .map((String? valor) {
        final int? ms = int.tryParse(valor ?? '');
        return ms == null ? null : deMilisegundos(ms);
      }),
);
