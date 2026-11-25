import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';

/// Clave de la preferencia "Vibración al anotar" (`true` o `false`).
const String clavePreferenciaVibracion = 'ajustes.vibracion';

/// Clave de la preferencia "Bloqueo automático": minutos fuera de la app antes
/// de pedir la contraseña otra vez.
const String clavePreferenciaBloqueo = 'ajustes.bloqueo_minutos';

/// Lo que se puede elegir: 0 = al salir de la app.
const List<int> opcionesBloqueoMinutos = <int>[0, 1, 5, 15];

/// Mientras no se elija otra cosa: 5 minutos. Lo bastante corto para que un
/// teléfono olvidado se cierre solo y lo bastante largo para no pedir la
/// contraseña a media captura cuando la pantalla se apaga entre entradas.
const int bloqueoPorOmision = 5;

/// Minutos de bloqueo automático. Un valor guardado que no sea una de las
/// opciones (dañado, o de una versión futura) se ignora y vale la omisión: nunca
/// se queda sin bloqueo por un dato raro.
final bloqueoMinutosProvider = StreamProvider<int>(
  (Ref ref) => ref
      .watch(preferenciaRepositorioProvider)
      .observar(clavePreferenciaBloqueo)
      .map((String? valor) {
        final int? m = int.tryParse(valor ?? '');
        return m != null && opcionesBloqueoMinutos.contains(m)
            ? m
            : bloqueoPorOmision;
      }),
);

/// Si la vibración leve de la captura está encendida. Lo está mientras no se
/// haya apagado: la primera vez no hay nada guardado.
final vibracionActivaProvider = StreamProvider<bool>(
  (Ref ref) => ref
      .watch(preferenciaRepositorioProvider)
      .observar(clavePreferenciaVibracion)
      .map((String? valor) => valor != 'false'),
);
