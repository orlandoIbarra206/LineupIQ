import 'dart:typed_data';
import 'dart:ui' show Rect;

/// Qué pasó con el menú de compartir del sistema.
enum ResultadoCompartir {
  /// La persona eligió dónde enviarlo (WhatsApp, guardar en archivos…).
  compartido,

  /// Cerró el menú sin elegir nada.
  cancelado,

  /// El sistema no informa qué pasó (pasa en algunas plataformas): se asume
  /// que el menú se abrió y no se avisa de nada.
  desconocido,
}

/// Convierte una contraseña en una clave de 32 bytes con una función lenta
/// (PBKDF2). Es una interfaz porque el cálculo es pesado: la app lo corre en un
/// hilo aparte y las pruebas, con pocas iteraciones, en el mismo.
abstract interface class DerivadorDeClave {
  Future<List<int>> derivar({
    required String contrasena,
    required List<int> sal,
    required int iteraciones,
  });
}

/// Contratos de servicios del dispositivo. Como los repositorios, la interfaz
/// vive en el dominio y la implementación en `core/data`.
abstract interface class ServicioCompartir {
  /// Abre el menú de compartir del sistema con un archivo generado en memoria.
  ///
  /// [nombreArchivo] es el nombre con el que llega a la otra app (con su
  /// extensión) y [tipoMime] su tipo ("image/png", "application/pdf"). [texto]
  /// acompaña al archivo donde la otra app lo admite. [origen] ancla el menú en
  /// iPad y Mac; en teléfonos se ignora.
  ///
  /// Lanza una `Falla` si el sistema no pudo abrir el menú.
  Future<ResultadoCompartir> compartirArchivo({
    required Uint8List bytes,
    required String nombreArchivo,
    required String tipoMime,
    required String texto,
    String? asunto,
    Rect? origen,
  });
}
