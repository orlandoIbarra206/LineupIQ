import 'package:flutter_driver/flutter_driver.dart' as driver;
import 'package:integration_test/integration_test_driver.dart';

/// Resume los tiempos de cuadro que registra `integration_test/rendimiento_test`
/// y los deja en `build/rendimiento_*.timeline_summary.json`.
///
///     flutter drive --driver=test_driver/rendimiento_driver.dart \
///       --target=integration_test/rendimiento_test.dart --profile -d <dispositivo>
Future<void> main() => integrationDriver(
  responseDataCallback: (Map<String, dynamic>? datos) async {
    if (datos == null) return;
    for (final String clave in <String>['captura', 'estadisticas']) {
      final Object? crudo = datos[clave];
      if (crudo == null) continue;
      final driver.Timeline linea = driver.Timeline.fromJson(
        crudo as Map<String, dynamic>,
      );
      final driver.TimelineSummary resumen = driver.TimelineSummary.summarize(
        linea,
      );
      await resumen.writeTimelineToFile(
        'rendimiento_$clave',
        pretty: true,
        includeSummary: true,
      );
    }
  },
);
