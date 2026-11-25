import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';

/// Lo que ocurre en un turno al bat, ya resuelto: el destino de cada corredor
/// y el bateador, y los totales que se derivan de ellos. En un robo de base
/// ([TipoResultado.esRobo]) no hay bateador: [bateadorId] es el corredor y
/// [movimientos] solo trae el suyo.
final class Jugada {
  const Jugada({
    required this.resultado,
    required this.bateadorId,
    required this.movimientos,
    required this.outsGenerados,
    required this.carrerasAnotadas,
    required this.carrerasImpulsadas,
  });

  final TipoResultado resultado;
  final String bateadorId;

  /// Un movimiento por corredor en base, más el del bateador. De la base más
  /// adelantada a la más atrasada y, al final, el bateador.
  final List<MovimientoCorredor> movimientos;
  final int outsGenerados;
  final int carrerasAnotadas;
  final int carrerasImpulsadas;
}
