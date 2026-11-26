import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/repositorios.dart';

/// Preferencias en un archivo JSON pequeño, **fuera de la base de datos**.
///
/// Sirve para lo que se necesita *antes* de abrir la base cifrada: la cuenta
/// (con la llave envuelta) y el contador de intentos fallidos. Se escribe de
/// forma atómica (a un archivo temporal que luego reemplaza al bueno): si la app
/// se cierra a media escritura queda el archivo anterior, nunca uno a medias.
class PreferenciaRepositorioArchivo implements PreferenciaRepositorio {
  PreferenciaRepositorioArchivo(this._archivo);

  final Future<File> Function() _archivo;

  Future<Map<String, String>>? _carga;
  Map<String, String> _datos = <String, String>{};
  Future<void> _cola = Future<void>.value();
  final StreamController<String> _cambios = StreamController<String>.broadcast(
    sync: true,
  );

  Future<Map<String, String>> _cargar() => _carga ??= _leer();

  Future<Map<String, String>> _leer() async {
    final File archivo = await _archivo();
    if (await archivo.exists()) {
      try {
        final Object? json = jsonDecode(await archivo.readAsString());
        if (json is Map<String, dynamic>) {
          _datos = <String, String>{
            for (final MapEntry<String, dynamic> e in json.entries)
              if (e.value is String) e.key: e.value as String,
          };
        }
      } on FormatException {
        // Archivo dañado: se trata como vacío (no hay cuenta).
      }
    }
    return _datos;
  }

  /// Aplica [cambio] a una copia, la escribe y solo entonces la adopta: si
  /// escribir falla, lo que se ve en memoria sigue igual que en el disco.
  Future<void> _escribir(
    String clave,
    void Function(Map<String, String> datos) cambio,
  ) {
    final Future<void> hecho = _cola.then((_) async {
      await _cargar();
      final Map<String, String> copia = Map<String, String>.of(_datos);
      cambio(copia);
      final File archivo = await _archivo();
      await archivo.parent.create(recursive: true);
      final File temporal = File('${archivo.path}.tmp');
      await temporal.writeAsString(jsonEncode(copia), flush: true);
      await temporal.rename(archivo.path);
      _datos = copia;
      _cambios.add(clave);
    });
    _cola = hecho.catchError((Object _) {});
    return hecho;
  }

  // Se lee `_datos` después de esperar la carga, no el mapa con que terminó de
  // cargar: cada escritura reemplaza `_datos` por una copia nueva y el mapa viejo
  // ya no vale.
  @override
  Future<String?> obtener(String clave) async {
    await _cargar();
    return _datos[clave];
  }

  @override
  Stream<String?> observar(String clave) =>
      Stream<String?>.multi((StreamController<String?> c) async {
        await _cargar();
        c.add(_datos[clave]);
        final StreamSubscription<String> sub = _cambios.stream
            .where((String k) => k == clave)
            .listen((_) => c.add(_datos[clave]));
        c.onCancel = sub.cancel;
      });

  @override
  Future<void> guardar(String clave, String valor) =>
      _escribir(clave, (Map<String, String> d) => d[clave] = valor);

  @override
  Future<void> eliminar(String clave) =>
      _escribir(clave, (Map<String, String> d) => d.remove(clave));
}
