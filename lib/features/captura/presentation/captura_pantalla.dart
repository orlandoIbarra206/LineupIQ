import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/proveedores.dart';
import '../../../app/rutas.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/domain/reglas_modalidad.dart';
import '../../../core/errors/falla.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../estadisticas/domain/estadisticas_resumen.dart';
import '../domain/situacion_juego.dart';
import '../domain/vista_captura.dart';
import 'captura_acciones_view_model.dart';
import 'captura_providers.dart';
import 'corregir_jugada_hoja.dart';
import 'etiquetas_captura.dart';
import 'robo_hoja.dart';

/// Captura en vivo: anota cada turno al bat con pocos toques. Todo se guarda
/// al instante; no existe un botón de guardar.
class CapturaPantalla extends ConsumerWidget {
  const CapturaPantalla({super.key, required this.juegoId});

  final String juegoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<VistaCaptura> vista = ref.watch(
      vistaCapturaProvider(juegoId),
    );
    final List<Jugador>? jugadores = ref.watch(jugadoresConBajasProvider).value;

    return switch (vista) {
      AsyncData(value: final VistaCaptura v) when jugadores != null =>
        v.juego.estado == EstadoJuego.enCurso
            ? _Captura(
                vista: v,
                jugadores: <String, Jugador>{
                  for (final Jugador j in jugadores) j.id: j,
                },
              )
            : _MensajeCaptura(
                icono: Icons.sports_baseball_outlined,
                titulo: l10n.capturaNoEnCursoTitulo,
                mensaje: l10n.capturaNoEnCursoMensaje,
                etiquetaBoton: l10n.botonVerJuego,
                onBoton: () => context.go(Rutas.juegoDetalle(juegoId)),
              ),
      AsyncError(:final Object error) => _MensajeCaptura(
        icono: Icons.error_outline,
        titulo: error is FallaRegla
            ? l10n.errorCapturaSinOrdenTitulo
            : l10n.errorCapturaDatosTitulo,
        mensaje: error is FallaRegla
            ? l10n.errorCapturaSinOrdenMensaje
            : l10n.errorCapturaDatosMensaje,
        etiquetaBoton: l10n.botonVolver,
        onBoton: () => context.pop(),
      ),
      _ => const Scaffold(body: SizedBox.shrink()),
    };
  }
}

class _MensajeCaptura extends StatelessWidget {
  const _MensajeCaptura({
    required this.icono,
    required this.titulo,
    required this.mensaje,
    required this.etiquetaBoton,
    required this.onBoton,
  });

  final IconData icono;
  final String titulo;
  final String mensaje;
  final String etiquetaBoton;
  final VoidCallback onBoton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LiqEmptyState(
          icon: icono,
          title: titulo,
          message: mensaje,
          action: LiqButton.secondary(
            label: etiquetaBoton,
            expanded: false,
            onPressed: onBoton,
          ),
        ),
      ),
    );
  }
}

class _Captura extends ConsumerWidget {
  const _Captura({required this.vista, required this.jugadores});

  final VistaCaptura vista;
  final Map<String, Jugador> jugadores;

  String _nombre(String id) => jugadores[id]?.nombre ?? '—';

  Future<void> _terminar(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = context.l10n;
    final bool confirmado = await mostrarDialogoConfirmacion(
      context,
      titulo: l10n.confirmarTerminarTitulo,
      mensaje: l10n.confirmarTerminarMensaje(
        vista.marcador.nosotros,
        vista.marcador.rival,
      ),
      etiquetaConfirmar: l10n.botonConfirmarTerminar,
      etiquetaCancelar: l10n.botonSeguirJugando,
    );
    if (!confirmado || !context.mounted) return;
    final bool ok = await ref
        .read(capturaAccionesProvider.notifier)
        .terminar(vista.juego.id);
    if (ok && context.mounted) {
      context.go(Rutas.juegoDetalle(vista.juego.id));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final CapturaAccionEstado estado = ref.watch(capturaAccionesProvider);
    final CapturaAcciones acciones = ref.read(capturaAccionesProvider.notifier);
    final Equipo? equipo = ref.watch(equipoActivoProvider).value;

    final bool pendiente = estado is CapturaTurnoPendiente;
    final bool bloqueado = pendiente || estado is CapturaEnProceso;
    final EventoTurno? ultimo = vista.ultimoEvento;
    final String bateadorId = vista.bateadorId;
    final Jugador? bateador = jugadores[bateadorId];

    // Línea del bateador en este juego ("hoy 1-2").
    final EstadisticasResumen hoy = const CalculadoraEstadisticas().calcular(
      vista.eventos.where((EventoTurno e) => e.jugadorId == bateadorId),
    );

    // Un robo no tiene corredores que corregir: se deshace y se anota de nuevo.
    final bool hayCorredoresQueCorregir =
        ultimo != null &&
        !ultimo.resultado.esRobo &&
        vista.situacionAntesDelUltimo().bases.cantidad > 0;
    final bool puedeRobar = vista.corredoresQueRoban.isNotEmpty;

    final String? errorGeneral = switch (estado) {
      CapturaConError() => l10n.errorAccionCaptura,
      _ => null,
    };

    // Con texto muy grande el bloque fijo se come casi toda la pantalla y deja
    // la zona de arriba (marcador, bateador y diamante) en una rendija: en ese
    // caso todo se desplaza junto y los botones se apilan.
    final bool textoGrande =
        MediaQuery.textScalerOf(context).scale(14) / 14 > 1.3;

    Widget bloqueDeAcciones(EdgeInsetsGeometry relleno) => Padding(
      padding: relleno,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (pendiente)
            _AvisoReintento(onReintentar: acciones.reintentarPendiente)
          else if (errorGeneral != null)
            Padding(
              padding: EdgeInsets.only(bottom: tokens.space.s8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  errorGeneral,
                  style: tokens.text.bodySmall.copyWith(
                    color: tokens.colors.dangerOnTint,
                  ),
                ),
              ),
            ),
          // "Robo de base" y "Corregir" van fijos, encima de los
          // resultados: en un teléfono de poca altura, la zona que se
          // desplaza no alcanza a mostrarlos y nadie los encontraba.
          if (puedeRobar || hayCorredoresQueCorregir)
            Padding(
              padding: EdgeInsets.only(bottom: tokens.space.s8),
              child: _FilaDeAcciones(
                apiladas: textoGrande,
                separacion: tokens.space.s8,
                botones: <Widget>[
                  if (puedeRobar)
                    LiqButton.secondary(
                      key: const ValueKey<String>('robo'),
                      label: l10n.botonRobo,
                      icon: Icons.directions_run,
                      onPressed: bloqueado
                          ? null
                          : () => mostrarHojaRobo(
                              context,
                              vista: vista,
                              jugadores: jugadores,
                            ),
                    ),
                  if (hayCorredoresQueCorregir)
                    LiqButton.secondary(
                      key: const ValueKey<String>('corregir'),
                      // Con el texto grande hay lugar para el nombre completo.
                      label: textoGrande
                          ? l10n.botonCorregirCorredores
                          : l10n.botonCorregirCorto,
                      semanticLabel: l10n.botonCorregirCorredores,
                      icon: Icons.edit_outlined,
                      onPressed: bloqueado
                          ? null
                          : () => mostrarHojaCorregir(
                              context,
                              vista: vista,
                              jugadores: jugadores,
                            ),
                    ),
                ],
              ),
            ),
          LiqResultGrid(
            options: opcionesDeResultado(l10n, situacion: vista.situacion),
            enabled: !bloqueado,
            selectedIndex: ultimo == null || ultimo.resultado.esRobo
                ? null
                : resultadosEnCuadricula.indexOf(ultimo.resultado),
            onSelected: (int i) =>
                acciones.registrar(vista.juego.id, resultadosEnCuadricula[i]),
          ),
          SizedBox(height: tokens.space.s8),
          LiqButton.secondary(
            key: const ValueKey<String>('deshacer'),
            label: l10n.botonDeshacer,
            icon: Icons.undo,
            onPressed: bloqueado || ultimo == null
                ? null
                : () => acciones.deshacer(vista.juego.id),
          ),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: <Widget>[
                // La entrada, los outs y "Terminar juego" quedan fijos arriba:
                // siempre a la vista aunque el contenido se desplace.
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    tokens.space.s12,
                    tokens.space.s8,
                    tokens.space.s20,
                    0,
                  ),
                  child: _Cabecera(
                    vista: vista,
                    onTerminar: bloqueado
                        ? null
                        : () => _terminar(context, ref),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      tokens.space.s12,
                      0,
                      tokens.space.s20,
                      tokens.space.s8,
                    ),
                    children: <Widget>[
                      Padding(
                        padding: EdgeInsets.only(left: tokens.space.s8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            SizedBox(height: tokens.space.s8),
                            _TarjetaMarcador(
                              vista: vista,
                              nombreEquipo: equipo?.nombre ?? '',
                              bloqueado: bloqueado,
                              onRival: (int delta) =>
                                  acciones.ajustarRival(vista.juego.id, delta),
                            ),
                            if (vista.misericordia != null) ...<Widget>[
                              SizedBox(height: tokens.space.s12),
                              _AvisoMisericordia(
                                misericordia: vista.misericordia!,
                                onTerminar: bloqueado
                                    ? null
                                    : () => _terminar(context, ref),
                              ),
                            ],
                            SizedBox(height: tokens.space.s12),
                            _TarjetaBateador(
                              nombre: bateador?.nombre ?? '—',
                              posicion: vista.posicionEnOrden,
                              hits: hoy.hits,
                              alBat: hoy.alBat,
                            ),
                            SizedBox(height: tokens.space.s8),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                ultimo == null
                                    ? l10n.capturaSinTurnos
                                    : l10n.capturaUltimoTurno(
                                        l10n.nombreResultado(ultimo.resultado),
                                        _nombre(ultimo.jugadorId),
                                      ),
                                style: tokens.text.bodySmall,
                              ),
                            ),
                            SizedBox(height: tokens.space.s16),
                            Center(
                              child: LiqDiamond(
                                size: 200,
                                occupied: <LiqBase>{
                                  if (vista.situacion.bases.primera != null)
                                    LiqBase.first,
                                  if (vista.situacion.bases.segunda != null)
                                    LiqBase.second,
                                  if (vista.situacion.bases.tercera != null)
                                    LiqBase.third,
                                },
                                semanticLabel: _descripcionBases(l10n),
                              ),
                            ),
                            SizedBox(height: tokens.space.s16),
                            Text(
                              l10n.capturaAyudaResultados,
                              style: tokens.text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (textoGrande)
                        bloqueDeAcciones(
                          EdgeInsets.only(
                            left: tokens.space.s8,
                            top: tokens.space.s8,
                          ),
                        ),
                    ],
                  ),
                ),
                if (!textoGrande)
                  bloqueDeAcciones(
                    EdgeInsets.fromLTRB(
                      tokens.space.s20,
                      tokens.space.s8,
                      tokens.space.s20,
                      tokens.space.s12,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "Bases vacías" o "Corredores: Ana en 1.ª, Beto en 3.ª".
  String _descripcionBases(AppLocalizations l10n) {
    final Bases bases = vista.situacion.bases;
    if (bases.estaVacia) return l10n.capturaBasesVacias;
    final List<String> partes = <String>[
      for (final (UbicacionCorredor base, String id) in bases.ocupadas.reversed)
        l10n.capturaCorredorEnBase(_nombre(id), l10n.etiquetaBase(base)),
    ];
    return l10n.capturaCorredores(partes.join(', '));
  }
}

/// Flecha de regreso, "Entrada N, alta", los outs y "Terminar juego".
class _Cabecera extends ConsumerWidget {
  const _Cabecera({required this.vista, required this.onTerminar});

  final VistaCaptura vista;
  final VoidCallback? onTerminar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;

    return Row(
      children: <Widget>[
        LiqPressable(
          key: const ValueKey<String>('volver-captura'),
          semanticLabel: l10n.botonVolver,
          onPressed: () => context.pop(),
          borderRadius: tokens.radius.all(tokens.radius.pill),
          child: Icon(
            Icons.arrow_back,
            size: 24,
            color: tokens.colors.textPrimary,
          ),
        ),
        SizedBox(width: tokens.space.s4),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              l10n.capturaEntrada(
                vista.situacion.entrada,
                l10n.etiquetaMitad(vista.juego.nuestraMitad),
              ),
              style: tokens.text.h2,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        LiqOutsIndicator(outs: vista.situacion.outs),
        SizedBox(width: tokens.space.s4),
        LiqPressable(
          key: const ValueKey<String>('terminar-juego'),
          semanticLabel: l10n.botonTerminarJuego,
          onPressed: onTerminar,
          borderRadius: tokens.radius.all(tokens.radius.pill),
          child: Icon(
            Icons.flag_outlined,
            size: 24,
            color: tokens.colors.textMuted,
          ),
        ),
      ],
    );
  }
}

/// Los botones de acción de la captura ("Robo de base" y "Corregir"): lado a
/// lado, o uno debajo del otro cuando el texto es muy grande y no caben.
class _FilaDeAcciones extends StatelessWidget {
  const _FilaDeAcciones({
    required this.botones,
    required this.apiladas,
    required this.separacion,
  });

  final List<Widget> botones;
  final bool apiladas;
  final double separacion;

  @override
  Widget build(BuildContext context) {
    if (apiladas) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < botones.length; i++) ...<Widget>[
            if (i > 0) SizedBox(height: separacion),
            botones[i],
          ],
        ],
      );
    }
    return Row(
      children: <Widget>[
        for (int i = 0; i < botones.length; i++) ...<Widget>[
          if (i > 0) SizedBox(width: separacion),
          Expanded(child: botones[i]),
        ],
      ],
    );
  }
}

/// Aviso de que el marcador cumple la regla de misericordia de la liga. No
/// obliga a nada: la persona decide si termina el juego o sigue.
class _AvisoMisericordia extends StatelessWidget {
  const _AvisoMisericordia({
    required this.misericordia,
    required this.onTerminar,
  });

  final Misericordia misericordia;
  final VoidCallback? onTerminar;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final String texto = misericordia.ganamos
        ? l10n.capturaMisericordiaGanando(
            misericordia.diferencia,
            misericordia.entradas,
          )
        : l10n.capturaMisericordiaPerdiendo(
            misericordia.diferencia,
            misericordia.entradas,
          );

    return LiqCard(
      key: const ValueKey<String>('aviso-misericordia'),
      color: tokens.colors.accentTint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            container: true,
            liveRegion: true,
            label: '${l10n.capturaMisericordiaTitulo}. $texto',
            excludeSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.flag_outlined,
                  size: 20,
                  color: tokens.colors.accent,
                ),
                SizedBox(width: tokens.space.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.capturaMisericordiaTitulo,
                        style: tokens.text.bodyStrong,
                      ),
                      SizedBox(height: tokens.space.s4),
                      Text(texto, style: tokens.text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: tokens.space.s12),
          LiqButton.secondary(
            key: const ValueKey<String>('terminar-por-misericordia'),
            label: l10n.botonTerminarPorMisericordia,
            onPressed: onTerminar,
          ),
        ],
      ),
    );
  }
}

/// Marcador de los dos equipos, con las carreras del rival ajustables.
class _TarjetaMarcador extends StatelessWidget {
  const _TarjetaMarcador({
    required this.vista,
    required this.nombreEquipo,
    required this.bloqueado,
    required this.onRival,
  });

  final VistaCaptura vista;
  final String nombreEquipo;
  final bool bloqueado;
  final ValueChanged<int> onRival;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final bool puede = vista.puedeAjustarRival && !bloqueado;
    final int enEntrada = vista.carrerasRivalEnEntrada;

    return LiqCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  label: '$nombreEquipo ${vista.marcador.nosotros}',
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          nombreEquipo.toUpperCase(),
                          style: tokens.text.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: tokens.space.s4),
                        LiqCifraAnimada(
                          key: const ValueKey<String>('marcador-nosotros'),
                          valor: vista.marcador.nosotros,
                          style: tokens.text.display,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  label: '${vista.juego.rival} ${vista.marcador.rival}',
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          vista.juego.rival.toUpperCase(),
                          style: tokens.text.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: tokens.space.s4),
                        LiqCifraAnimada(
                          key: const ValueKey<String>('marcador-rival'),
                          valor: vista.marcador.rival,
                          style: tokens.text.display,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: tokens.space.s8),
          // Carreras del rival en la entrada que corresponde.
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              if (vista.puedeAjustarRival)
                Flexible(
                  child: Text(
                    l10n.capturaCarrerasRivalEntrada(vista.entradaRival),
                    style: tokens.text.bodySmall,
                    textAlign: TextAlign.end,
                  ),
                ),
              LiqPressable(
                key: const ValueKey<String>('rival-menos'),
                semanticLabel: l10n.accionQuitarCarreraRival,
                onPressed: puede && enEntrada > 0 ? () => onRival(-1) : null,
                borderRadius: tokens.radius.all(tokens.radius.pill),
                child: Icon(
                  Icons.remove_circle_outline,
                  size: 26,
                  color: tokens.colors.textPrimary,
                ),
              ),
              if (vista.puedeAjustarRival)
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 24),
                  child: Text(
                    '$enEntrada',
                    style: tokens.text.bodyStrong,
                    textAlign: TextAlign.center,
                  ),
                ),
              LiqPressable(
                key: const ValueKey<String>('rival-mas'),
                semanticLabel: l10n.accionSumarCarreraRival,
                onPressed: puede ? () => onRival(1) : null,
                borderRadius: tokens.radius.all(tokens.radius.pill),
                child: Icon(
                  Icons.add_circle_outline,
                  size: 26,
                  color: tokens.colors.accent,
                ),
              ),
            ],
          ),
          if (!vista.puedeAjustarRival)
            Text(
              l10n.capturaRivalEspera,
              style: tokens.text.bodySmall,
              textAlign: TextAlign.end,
            ),
        ],
      ),
    );
  }
}

/// Quién batea ahora y cómo lleva el juego.
class _TarjetaBateador extends StatelessWidget {
  const _TarjetaBateador({
    required this.nombre,
    required this.posicion,
    required this.hits,
    required this.alBat,
  });

  final String nombre;
  final int posicion;
  final int hits;
  final int alBat;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;

    return LiqCard(
      child: MergeSemantics(
        child: Row(
          children: <Widget>[
            LiqAvatar(name: nombre),
            SizedBox(width: tokens.space.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    nombre,
                    style: tokens.text.bodyStrong,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: tokens.space.s4),
                  Text(
                    l10n.capturaBateando(posicion, hits, alBat),
                    style: tokens.text.bodySmall,
                  ),
                ],
              ),
            ),
            SizedBox(width: tokens.space.s8),
            LiqStatusPill(label: l10n.capturaEnTurno, tone: LiqPillTone.accent),
          ],
        ),
      ),
    );
  }
}

/// Aviso de que el último turno no se pudo guardar, con el botón de reintento.
class _AvisoReintento extends StatelessWidget {
  const _AvisoReintento({required this.onReintentar});

  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;

    return Padding(
      padding: EdgeInsets.only(bottom: tokens.space.s8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.colors.dangerTint,
          borderRadius: tokens.radius.all(tokens.radius.md),
          border: Border.all(
            color: tokens.colors.dangerOnTint.withValues(alpha: 0.5),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(tokens.space.s12),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.errorGuardarTurno,
                    style: tokens.text.bodySmall.copyWith(
                      color: tokens.colors.dangerOnTint,
                    ),
                  ),
                ),
              ),
              SizedBox(width: tokens.space.s8),
              LiqButton.secondary(
                key: const ValueKey<String>('reintentar-turno'),
                label: l10n.botonReintentarGuardado,
                expanded: false,
                onPressed: onReintentar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
