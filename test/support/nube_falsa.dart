import 'package:lineupiq/core/domain/nube.dart';
import 'package:lineupiq/core/errors/falla.dart';

/// La cuenta en la nube, falsa: guarda las cuentas en memoria.
class CuentaNubeFalsa implements CuentaNube {
  /// correo → (contraseña, nombre)
  final Map<String, (String, String)> cuentas = <String, (String, String)>{};

  String? _sesion;

  /// Hace que la siguiente operación falle (por ejemplo, sin internet).
  FallaNube? falla;

  /// Correos a los que se pidió restablecer la contraseña.
  final List<String> restablecimientos = <String>[];

  void _comprobar() {
    final FallaNube? f = falla;
    if (f != null) throw f;
  }

  @override
  String? get correoActual => _sesion;

  @override
  Future<void> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  }) async {
    _comprobar();
    if (cuentas.containsKey(correo.trim())) {
      throw const FallaNube(MotivoNube.correoEnUso, 'ya existe');
    }
    cuentas[correo.trim()] = (contrasena, nombre);
    _sesion = correo.trim();
  }

  @override
  Future<String?> entrar({
    required String correo,
    required String contrasena,
  }) async {
    _comprobar();
    final (String, String)? cuenta = cuentas[correo.trim()];
    if (cuenta == null || cuenta.$1 != contrasena) {
      throw const FallaNube(MotivoNube.credenciales, 'no coincide');
    }
    _sesion = correo.trim();
    return cuenta.$2;
  }

  @override
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  }) async {
    _comprobar();
    final String? correo = _sesion;
    if (correo == null) {
      throw const FallaNube(MotivoNube.sinSesion, 'sin sesión');
    }
    cuentas[correo] = (nueva, cuentas[correo]!.$2);
  }

  @override
  Future<void> restablecerPorCorreo(String correo) async {
    _comprobar();
    restablecimientos.add(correo);
  }

  @override
  Future<void> salir() async => _sesion = null;
}

/// La base de datos en la nube, falsa.
class AlmacenNubeFalso implements AlmacenNube {
  /// colección → id → campos
  final Map<String, Map<String, Map<String, Object?>>> datos =
      <String, Map<String, Map<String, Object?>>>{};

  FallaNube? falla;

  /// Si no se confirma la subida (como sin señal).
  bool confirma = true;

  int escrituras = 0;

  @override
  Future<void> escribir(List<DocumentoNube> documentos) async {
    final FallaNube? f = falla;
    if (f != null) throw f;
    for (final DocumentoNube d in documentos) {
      datos.putIfAbsent(
        d.coleccion,
        () => <String, Map<String, Object?>>{},
      )[d.id] = d.campos;
      escrituras++;
    }
  }

  @override
  Future<Map<String, List<Map<String, Object?>>>> leerTodo() async {
    final FallaNube? f = falla;
    if (f != null) throw f;
    return <String, List<Map<String, Object?>>>{
      for (final MapEntry<String, Map<String, Map<String, Object?>>> c
          in datos.entries)
        c.key: c.value.values.toList(),
    };
  }

  @override
  Future<bool> confirmarSubida(Duration plazo) async => confirma;
}
