import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../domain/maquina_juego.dart';
import '../domain/situacion_juego.dart';
import '../domain/vista_captura.dart';
import 'captura_acciones_view_model.dart';
import 'etiquetas_captura.dart';

/// Abre la hoja para corregir a los corredores del último turno.
Future<void> mostrarHojaCorregir(
  BuildContext context, {
  required VistaCaptura vista,
  required Map<String, Jugador> jugadores,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.liq.colors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.liq.radius.xl),
      ),
      side: BorderSide(color: context.liq.colors.border),
    ),
    builder: (BuildContext _) =>
        _HojaCorregir(vista: vista, jugadores: jugadores),
  );
}

/// Un corredor que estaba en base cuando se anotó el último turno.
class _Corredor {
  const _Corredor({
    required this.jugadorId,
    required this.desde,
    required this.destinoEstandar,
  });

  final String jugadorId;
  final UbicacionCorredor desde;
  final UbicacionCorredor destinoEstandar;
}

class _HojaCorregir extends ConsumerStatefulWidget {
  const _HojaCorregir({required this.vista, required this.jugadores});

  final VistaCaptura vista;
  final Map<String, Jugador> jugadores;

  @override
  ConsumerState<_HojaCorregir> createState() => _HojaCorregirState();
}

class _HojaCorregirState extends ConsumerState<_HojaCorregir> {
  late final EventoTurno _ultimo = widget.vista.ultimoEvento!;
  late final List<_Corredor> _corredores = _leerCorredores();
  late final Map<String, UbicacionCorredor> _destinos =
      <String, UbicacionCorredor>{
        for (final _Corredor c in _corredores) c.jugadorId: c.destinoEstandar,
      };

  @override
  void initState() {
    super.initState();
    // Un error de una corrección anterior no debe verse al abrir la hoja.
    Future<void>.microtask(
      () => ref.read(capturaAccionesProvider.notifier).limpiarError(),
    );
  }

  /// Los corredores que había en base antes del último turno y su destino con
  /// las reglas estándar.
  List<_Corredor> _leerCorredores() {
    final SituacionJuego antes = widget.vista.situacionAntesDelUltimo();
    return <_Corredor>[
      for (final MovimientoCorredor m in MaquinaJuego.movimientosPorDefecto(
        antes,
        _ultimo.resultado,
        _ultimo.jugadorId,
      ))
        if (m.desde != UbicacionCorredor.bateo)
          _Corredor(
            jugadorId: m.jugadorId,
            desde: m.desde,
            destinoEstandar: m.hasta,
          ),
    ];
  }

  String _nombre(String id) => widget.jugadores[id]?.nombre ?? '—';

  /// Destinos posibles para un corredor: quedarse, cada base más adelantada,
  /// anotar o quedar out.
  List<LiqOpcion<UbicacionCorredor>> _opciones(
    _Corredor c,
    AppLocalizations l10n,
  ) {
    const List<UbicacionCorredor> bases = <UbicacionCorredor>[
      UbicacionCorredor.primera,
      UbicacionCorredor.segunda,
      UbicacionCorredor.tercera,
    ];
    final int indice = bases.indexOf(c.desde);
    return <LiqOpcion<UbicacionCorredor>>[
      LiqOpcion<UbicacionCorredor>(
        valor: c.desde,
        etiqueta: l10n.destinoSeQueda(l10n.etiquetaBase(c.desde)),
      ),
      for (final UbicacionCorredor b in bases.skip(indice + 1))
        LiqOpcion<UbicacionCorredor>(
          valor: b,
          etiqueta: l10n.destinoLlegaA(l10n.etiquetaBase(b)),
        ),
      LiqOpcion<UbicacionCorredor>(
        valor: UbicacionCorredor.home,
        etiqueta: l10n.destinoAnota,
      ),
      LiqOpcion<UbicacionCorredor>(
        valor: UbicacionCorredor.out,
        etiqueta: l10n.destinoOut,
      ),
    ];
  }

  Future<void> _aplicar() async {
    final bool ok = await ref
        .read(capturaAccionesProvider.notifier)
        .corregirUltimo(widget.vista.juego.id, _destinos);
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final CapturaAccionEstado estado = ref.watch(capturaAccionesProvider);
    final bool enProceso = estado is CapturaEnProceso;
    final String? error = switch (estado) {
      CapturaConError(tipo: ErrorCaptura.correccionInvalida) =>
        l10n.errorCorreccionInvalida,
      CapturaConError() => l10n.errorAccionCaptura,
      _ => null,
    };

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          tokens.space.s20,
          tokens.space.s20,
          tokens.space.s20,
          tokens.space.s16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Título, explicación y corredores se desplazan juntos; solo los
            // botones quedan fijos, para que con texto muy grande (o una
            // pantalla chica) siempre se puedan tocar.
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: Text(l10n.corregirTitulo, style: tokens.text.h1),
                    ),
                    SizedBox(height: tokens.space.s8),
                    Text(
                      l10n.corregirSubtitulo(
                        l10n.nombreResultado(_ultimo.resultado),
                        _nombre(_ultimo.jugadorId),
                      ),
                      style: tokens.text.bodySmall,
                    ),
                    SizedBox(height: tokens.space.s20),
                    if (_corredores.isEmpty)
                      Text(l10n.corregirSinCorredores, style: tokens.text.body),
                    for (final _Corredor c in _corredores)
                      Padding(
                        padding: EdgeInsets.only(bottom: tokens.space.s16),
                        child: LiqSelectorOpciones<UbicacionCorredor>(
                          key: ValueKey<String>('corregir-${c.jugadorId}'),
                          etiqueta: l10n.corregirCorredor(
                            _nombre(c.jugadorId),
                            l10n.etiquetaBase(c.desde),
                          ),
                          initialValue: c.destinoEstandar,
                          opciones: _opciones(c, l10n),
                          onChanged: (UbicacionCorredor d) =>
                              _destinos[c.jugadorId] = d,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (error != null) ...<Widget>[
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: tokens.text.bodySmall.copyWith(
                    color: tokens.colors.dangerOnTint,
                  ),
                ),
              ),
              SizedBox(height: tokens.space.s12),
            ],
            LiqButton.primary(
              key: const ValueKey<String>('aplicar-correccion'),
              label: l10n.botonAplicarCorreccion,
              onPressed: enProceso || _corredores.isEmpty ? null : _aplicar,
            ),
            SizedBox(height: tokens.space.s12),
            LiqButton.secondary(
              label: l10n.botonCancelar,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
