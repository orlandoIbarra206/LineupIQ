import 'dart:convert';

/// Lo que se guarda de una contraseña (o de un código de recuperación): nunca el
/// texto, solo el resultado de la función lenta (PBKDF2) con una sal al azar.
///
/// Se guarda como un solo texto versionado,
/// `pbkdf2-sha256$<iteraciones>$<sal>$<hash>` (base64 sin relleno), para poder
/// subir las iteraciones o cambiar de algoritmo sin tocar las cuentas viejas:
/// cada una dice con qué parámetros se calculó.
final class Credencial {
  const Credencial({
    required this.iteraciones,
    required this.sal,
    required this.hash,
  });

  static const String _prefijo = 'pbkdf2-sha256';

  final int iteraciones;
  final List<int> sal;
  final List<int> hash;

  String codificar() =>
      '$_prefijo\$$iteraciones\$${_base64(sal)}\$${_base64(hash)}';

  /// `null` si [texto] no es una credencial válida (vacío, de otra versión o
  /// dañado): quien lo lea debe tratarlo como "no hay".
  static Credencial? decodificar(String? texto) {
    if (texto == null) return null;
    final List<String> partes = texto.split(r'$');
    if (partes.length != 4 || partes[0] != _prefijo) return null;
    final int? iteraciones = int.tryParse(partes[1]);
    if (iteraciones == null || iteraciones < 1) return null;
    try {
      final List<int> sal = base64Url.decode(base64Url.normalize(partes[2]));
      final List<int> hash = base64Url.decode(base64Url.normalize(partes[3]));
      if (sal.isEmpty || hash.isEmpty) return null;
      return Credencial(iteraciones: iteraciones, sal: sal, hash: hash);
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
