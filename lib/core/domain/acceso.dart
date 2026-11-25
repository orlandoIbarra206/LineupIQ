import 'dart:math' as math;

/// Quién puede usar la app en este momento. Lo decide el repositorio de acceso
/// y el router lo traduce en pantallas: sin cuenta se crea una, con la cuenta
/// bloqueada se pide la contraseña y con la sesión abierta se ve la app.
sealed class EstadoAcceso {
  const EstadoAcceso();
}

/// Todavía no hay cuenta en este teléfono (primer uso).
final class SinCuenta extends EstadoAcceso {
  const SinCuenta();

  @override
  bool operator ==(Object other) => other is SinCuenta;

  @override
  int get hashCode => (SinCuenta).hashCode;
}

/// Hay cuenta pero la sesión está cerrada: hace falta la contraseña. Se llega
/// aquí al abrir la app, al cerrar la sesión y al volver tras el bloqueo
/// automático.
final class Bloqueada extends EstadoAcceso {
  const Bloqueada({
    required this.usuario,
    this.intentosFallidos = 0,
    this.esperaHasta,
    this.entradaRapida = false,
  });

  final String usuario;

  /// La persona activó entrar con el PIN, patrón o huella del teléfono: la
  /// pantalla de bloqueo ofrece ese botón además de la contraseña.
  final bool entradaRapida;

  /// Contraseñas incorrectas seguidas desde la última vez que se entró.
  final int intentosFallidos;

  /// Mientras sea futuro, no se aceptan intentos (bloqueo por demasiados
  /// fallos). Si ya pasó, se puede volver a intentar.
  final DateTime? esperaHasta;

  @override
  bool operator ==(Object other) =>
      other is Bloqueada &&
      other.usuario == usuario &&
      other.intentosFallidos == intentosFallidos &&
      other.esperaHasta == esperaHasta &&
      other.entradaRapida == entradaRapida;

  @override
  int get hashCode =>
      Object.hash(usuario, intentosFallidos, esperaHasta, entradaRapida);
}

/// La contraseña ya se comprobó: la app está abierta.
final class Abierta extends EstadoAcceso {
  const Abierta({required this.usuario, this.entradaRapida = false});

  final String usuario;

  /// Entrar con el PIN del teléfono está activada (ver [Bloqueada]).
  final bool entradaRapida;

  @override
  bool operator ==(Object other) =>
      other is Abierta &&
      other.usuario == usuario &&
      other.entradaRapida == entradaRapida;

  @override
  int get hashCode => Object.hash(usuario, entradaRapida);
}

/// Qué tiene mal una contraseña nueva.
enum ErrorContrasena { vacia, corta, larga }

/// Reglas de la contraseña. No se recortan los espacios: cuentan como
/// caracteres. El mínimo es modesto a propósito (se teclea en la cancha, con
/// una mano) y lo compensan el hash lento y el bloqueo tras los fallos.
abstract final class ReglasContrasena {
  static const int minimo = 6;
  static const int maximo = 64;

  /// `null` si [texto] sirve; si no, qué tiene mal.
  static ErrorContrasena? validar(String? texto) {
    final String t = texto ?? '';
    if (t.isEmpty) return ErrorContrasena.vacia;
    if (t.length < minimo) return ErrorContrasena.corta;
    if (t.length > maximo) return ErrorContrasena.larga;
    return null;
  }
}

/// Cuánto hay que esperar después de equivocarse varias veces. Frena a quien
/// adivina contraseñas probando una por una: cinco fallos seguidos bloquean 30
/// segundos y cada fallo después alarga la espera.
abstract final class PoliticaIntentos {
  /// Fallos que se permiten antes de la primera espera.
  static const int intentosLibres = 5;

  /// La espera que dispara el fallo número [fallos], o `null` si todavía no toca.
  static Duration? espera(int fallos) {
    if (fallos < intentosLibres) return null;
    return switch (fallos - intentosLibres) {
      0 => const Duration(seconds: 30),
      1 => const Duration(minutes: 1),
      2 => const Duration(minutes: 5),
      3 => const Duration(minutes: 15),
      _ => const Duration(hours: 1),
    };
  }

  /// Intentos que quedan antes de la próxima espera.
  static int restantes(int fallos) => math.max(0, intentosLibres - fallos);
}

/// El código de recuperación: 16 caracteres al azar (80 bits) que se muestran
/// una sola vez al crear la cuenta. Es la única forma de volver a entrar sin la
/// contraseña, porque en modo local no hay nube ni correo que la restablezca.
abstract final class CodigoRecuperacion {
  /// Sin I, O, 0 ni 1, que se confunden al copiarlos a mano.
  static const String alfabeto = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const int largo = 16;

  /// Pasa a mayúsculas y deja solo letras y números del alfabeto: quita los
  /// guiones, los espacios y cualquier otro símbolo.
  static String normalizar(String escrito) {
    final StringBuffer b = StringBuffer();
    for (final int rune in escrito.toUpperCase().runes) {
      final String c = String.fromCharCode(rune);
      if (alfabeto.contains(c)) b.write(c);
    }
    return b.toString();
  }

  /// `true` si [escrito] trae exactamente los 16 caracteres de un código.
  static bool tieneForma(String escrito) => normalizar(escrito).length == largo;

  /// `ABCD-EFGH-JKLM-NPQR`, para mostrarlo.
  static String formatear(String normalizado) {
    final List<String> grupos = <String>[
      for (int i = 0; i < normalizado.length; i += 4)
        normalizado.substring(i, math.min(i + 4, normalizado.length)),
    ];
    return grupos.join('-');
  }
}
