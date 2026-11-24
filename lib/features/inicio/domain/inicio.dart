import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';

/// Momento del día para el saludo de Inicio.
enum Saludo { manana, tarde, noche }

/// "Buenos días" de 5:00 a 11:59, "buenas tardes" de 12:00 a 18:59 y "buenas
/// noches" el resto.
Saludo saludoPara(DateTime ahora) {
  final int h = ahora.hour;
  if (h >= 5 && h < 12) return Saludo.manana;
  if (h >= 12 && h < 19) return Saludo.tarde;
  return Saludo.noche;
}

/// El juego que Inicio ofrece anotar:
///
/// 1. uno **en curso** (el más reciente), para retomarlo;
/// 2. si no, el programado más próximo desde hoy;
/// 3. si no queda ninguno por venir, el programado pasado más reciente: se
///    permiten fechas pasadas para registrar un juego que ya se jugó, así que
///    uno pendiente de anotar sigue siendo "el siguiente".
///
/// `null` si no hay juegos por jugar.
Juego? elegirProximoJuego(Iterable<Juego> juegos, DateTime ahora) {
  final List<Juego> enCurso =
      juegos.where((Juego j) => j.estado == EstadoJuego.enCurso).toList()
        ..sort((Juego a, Juego b) => b.fechaHora.compareTo(a.fechaHora));
  if (enCurso.isNotEmpty) return enCurso.first;

  final List<Juego> programados =
      juegos.where((Juego j) => j.estado == EstadoJuego.programado).toList()
        ..sort((Juego a, Juego b) => a.fechaHora.compareTo(b.fechaHora));
  if (programados.isEmpty) return null;

  final DateTime inicioDeHoy = DateTime(ahora.year, ahora.month, ahora.day);
  for (final Juego j in programados) {
    if (!j.fechaHora.toLocal().isBefore(inicioDeHoy)) return j;
  }
  return programados.last;
}
