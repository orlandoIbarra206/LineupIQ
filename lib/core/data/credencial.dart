import 'dart:convert';

/// Lo que se guarda de una contraseña (o de un código de recuperación): nunca el
/// texto, solo un verificador (sale de la función lenta PBKDF2 con una sal al
/// azar) y la llave de la base de datos envuelta con esa misma contraseña.
///
/// Se guarda como un solo texto versionado,
/// `pbkdf2-sha256$<iteraciones>$<sal>$<verificador>$<llave envuelta>` (base64
/// sin relleno), para poder subir las iteraciones o cambiar de algoritmo sin
/// tocar las cuentas viejas: cada una dice con qué parámetros se calculó. Todo
/// va en un solo texto para que se guarde de golpe: una escritura a medias no
/// deja un verificador con la llave de otro.
final class Credencial {
  const Credencial({
    required this.iteraciones,
    required this.sal,
    required this.hash,
    this.llave = const <int>[],
  });

  static const String _prefijo = 'pbkdf2-sha256';

  final int iteraciones;
  final List<int> sal;

  /// El verificador: lo que se compara para saber si el secreto es correcto.
  final List<int> hash;

  /// La llave de la base envuelta con el secreto. Vacía en credenciales que no
  /// la traen (de antes del cifrado de la base).
  final List<int> llave;

  String codificar() =>
      '$_prefijo\$$iteraciones\$${_base64(sal)}\$${_base64(hash)}'
      '${llave.isEmpty ? '' : '\$${_base64(llave)}'}';

  /// `null` si [texto] no es una credencial válida (vacío, de otra versión o
  /// dañado): quien lo lea debe tratarlo como "no hay".
  static Credencial? decodificar(String? texto) {
    if (texto == null) return null;
    final List<String> partes = texto.split(r'$');
    if ((partes.length != 4 && partes.length != 5) || partes[0] != _prefijo) {
      return null;
    }
    final int? iteraciones = int.tryParse(partes[1]);
    if (iteraciones == null || iteraciones < 1) return null;
    try {
      final List<int> sal = base64Url.decode(base64Url.normalize(partes[2]));
      final List<int> hash = base64Url.decode(base64Url.normalize(partes[3]));
      final List<int> llave = partes.length == 5
          ? base64Url.decode(base64Url.normalize(partes[4]))
          : const <int>[];
      if (sal.isEmpty || hash.isEmpty) return null;
      return Credencial(
        iteraciones: iteraciones,
        sal: sal,
        hash: hash,
        llave: llave,
      );
    } on FormatException {
      return null;
    }
  }

  /// Compara [otro] con el hash guardado en tiempo constante: no se detiene en
  /// el primer byte distinto, así el tiempo que tarda no delata cuántos
  /// acertó quien adivina.
  bool coincideCon(List<int> otro) {
    if (otro.length != hash.length) return false;
    int diferencia = 0;
    for (int i = 0; i < hash.length; i++) {
      diferencia |= hash[i] ^ otro[i];
    }
    return diferencia == 0;
  }

  static String _base64(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');
}
