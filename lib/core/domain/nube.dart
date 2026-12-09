/// Contratos de la nube. La app habla solo con estas interfaces; la
/// implementación con Firebase vive en `core/data` y las pruebas usan una falsa.
///
/// Los métodos lanzan `FallaNube`.
library;

/// La cuenta en la nube: correo y contraseña.
abstract interface class CuentaNube {
  /// El correo de la sesión abierta en la nube, o `null` si no hay.
  String? get correoActual;

  /// Crea la cuenta y su perfil, y deja la sesión abierta.
  Future<void> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  });

  /// Abre la sesión. Devuelve el nombre del perfil, o `null` si no tiene.
  Future<String?> entrar({required String correo, required String contrasena});

  /// Cambia la contraseña de la sesión abierta; pide la actual.
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  });

  /// Manda el correo para elegir una contraseña nueva.
  Future<void> restablecerPorCorreo(String correo);

  Future<void> salir();
}

/// Un documento de la nube: la fila [id] de la colección [coleccion].
final class DocumentoNube {
  const DocumentoNube(this.coleccion, this.id, this.campos);

  final String coleccion;
  final String id;
  final Map<String, Object?> campos;
}

/// La base de datos en la nube de la persona con sesión abierta.
abstract interface class AlmacenNube {
  /// Escribe (crea o reemplaza) los documentos. Sin conexión quedan en cola y se
  /// suben solos al volver la señal: no espera a que el servidor conteste.
  Future<void> escribir(List<DocumentoNube> documentos);

  /// Todo lo guardado en la nube, por colección. Necesita conexión.
  Future<Map<String, List<Map<String, Object?>>>> leerTodo();

  /// Espera a que lo pendiente llegue al servidor. `false` si no llegó en
  /// [plazo] (sin señal).
  Future<bool> confirmarSubida(Duration plazo);
}

/// Los datos de este teléfono: la base cifrada y la cuenta guardada.
abstract interface class DatosDelTelefono {
  /// Los borra todos y deja la app como recién instalada. Se usa al salir de la
  /// cuenta: lo que está en la nube no se toca.
  Future<void> borrarTodo();
}
