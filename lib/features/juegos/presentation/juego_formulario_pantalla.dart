import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/proveedores.dart';
import '../../../app/rutas.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/enums.dart';
import '../../../core/domain/reglas_modalidad.dart';
import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';
import '../../equipo/presentation/jugadores_providers.dart';
import '../domain/validacion_juego.dart';
import 'etiquetas_juego.dart';
import 'guardar_juego_view_model.dart';
import 'juegos_providers.dart';
import 'planificacion_args.dart';

/// Alta o edición de un juego programado. Sin [juegoId] crea uno nuevo.
class JuegoFormularioPantalla extends ConsumerWidget {
  const JuegoFormularioPantalla({super.key, this.juegoId});

  final String? juegoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Equipo? equipo = ref.watch(equipoActivoProvider).value;
    final List<Jugador>? jugadores = ref.watch(jugadoresProvider).value;
    const Widget cargando = Scaffold(body: SizedBox.shrink());
    if (equipo == null || jugadores == null) return cargando;

    final String? id = juegoId;
    if (id == null) {
      return _Formulario(equipo: equipo, jugadores: jugadores);
    }

    final AsyncValue<Juego?> juego = ref.watch(juegoPorIdProvider(id));
    final AsyncValue<Map<String, bool>> asistencia = ref.watch(
      asistenciaDeJuegoProvider(id),
    );
    final AsyncValue<List<String>> orden = ref.watch(ordenDeJuegoProvider(id));

    if (juego is AsyncData<Juego?> && juego.value == null) {
      return const _JuegoNoEncontrado();
    }
    final Juego? actual = juego.value;
    final Map<String, bool>? asistenciaActual = asistencia.value;
    final List<String>? ordenActual = orden.value;
    if (actual == null || asistenciaActual == null || ordenActual == null) {
      return cargando;
    }
    return _Formulario(
      equipo: equipo,
      jugadores: jugadores,
      inicial: actual,
      asistenciaInicial: asistenciaActual,
      ordenInicial: ordenActual,
    );
  }
}

class _JuegoNoEncontrado extends StatelessWidget {
  const _JuegoNoEncontrado();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LiqEmptyState(
          icon: Icons.sports_baseball_outlined,
          title: context.l10n.errorJuegoNoEncontradoTitulo,
          message: context.l10n.errorJuegoNoEncontrado,
          action: LiqButton.secondary(
            label: context.l10n.botonVolver,
            expanded: false,
            onPressed: () => context.pop(),
          ),
        ),
      ),
    );
  }
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario({
    required this.equipo,
    required this.jugadores,
    this.inicial,
    this.asistenciaInicial,
    this.ordenInicial,
  });

  final Equipo equipo;
  final List<Jugador> jugadores;
  final Juego? inicial;
  final Map<String, bool>? asistenciaInicial;
  final List<String>? ordenInicial;

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final FocusNode _rivalFocus = FocusNode();
  final FocusNode _entradasFocus = FocusNode();
  final FocusNode _bateadoresFocus = FocusNode();

  late final TextEditingController _rival = TextEditingController(
    text: widget.inicial?.rival ?? '',
  );
  late final TextEditingController _lugar = TextEditingController(
    text: widget.inicial?.lugar ?? '',
  );
  // Un juego nuevo parte con las reglas de la liga para su modalidad (7 entradas
  // y 10 bateadores); uno existente, con lo que se guardó.
  late final ReglasModalidad _reglas = ReglasModalidad.de(
    widget.inicial?.tipoJuego ?? widget.equipo.tipoJuego,
  );
  late final TextEditingController _entradas = TextEditingController(
    text: '${widget.inicial?.entradasProgramadas ?? _reglas.entradas}',
  );
  late final TextEditingController _bateadores = TextEditingController(
    text: '${widget.inicial?.bateadoresEnOrden ?? _reglas.bateadoresEnOrden}',
  );

  late DateTime _fecha = _inicialFecha();
  late TimeOfDay _hora = _inicialHora();
  late CategoriaJuego _categoria =
      widget.inicial?.categoria ?? CategoriaJuego.temporada;
  late TipoJuego _tipoJuego =
      widget.inicial?.tipoJuego ?? widget.equipo.tipoJuego;
  late bool _somosLocales = widget.inicial?.somosLocales ?? true;

  /// Quiénes asisten. Un juego nuevo parte con toda la plantilla presente;
  /// uno existente, con lo que se guardó (quien llegó después no está).
  late Set<String> _presentes = widget.asistenciaInicial == null
      ? <String>{for (final Jugador j in widget.jugadores) j.id}
      : <String>{
          for (final MapEntry<String, bool> e
              in widget.asistenciaInicial!.entries)
            if (e.value) e.key,
        };

  late List<String> _orden = <String>[...?widget.ordenInicial];

  AutovalidateMode _autovalidar = AutovalidateMode.disabled;

  bool get _esEdicion => widget.inicial != null;

  DateTime _inicialFecha() {
    final DateTime? existente = widget.inicial?.fechaHora.toLocal();
    final DateTime base = existente ?? DateTime.now();
    return DateTime(base.year, base.month, base.day);
  }

  TimeOfDay _inicialHora() {
    final DateTime? existente = widget.inicial?.fechaHora.toLocal();
    if (existente != null) return TimeOfDay.fromDateTime(existente);
    // Un juego nuevo parte en la siguiente hora en punto.
    return TimeOfDay(hour: (DateTime.now().hour + 1) % 24, minute: 0);
  }

  @override
  void dispose() {
    _rivalFocus.dispose();
    _entradasFocus.dispose();
    _bateadoresFocus.dispose();
    _rival.dispose();
    _lugar.dispose();
    _entradas.dispose();
    _bateadores.dispose();
    super.dispose();
  }

  /// Quita el foco del campo de texto antes de abrir un selector u otra
  /// pantalla: si no, al volver Flutter se lo devuelve al campo y reabre el
  /// teclado sin que nadie lo pida.
  void _soltarFoco() => FocusManager.instance.primaryFocus?.unfocus();
  String? _validarRival(String? texto) {
    final AppLocalizations l10n = context.l10n;
    return switch (ValidacionJuego.rival(texto)) {
      ErrorRival.vacio => l10n.errorRivalVacio,
      ErrorRival.largo => l10n.errorRivalLargo,
      null => null,
    };
  }

  String? _validarEntradas(String? texto) =>
      ValidacionJuego.entradasValidas(texto)
      ? null
      : context.l10n.errorEntradas;

  String? _validarBateadores(String? texto) =>
      ValidacionJuego.bateadoresValidos(texto)
      ? null
      : context.l10n.errorBateadores;

  int get _maximoBateadores =>
      ValidacionJuego.bateadoresValidos(_bateadores.text)
      ? ValidacionJuego.entero(_bateadores.text)
      : _reglas.bateadoresEnOrden;

  Future<void> _elegirFecha() async {
    _soltarFoco();
    final DateTime? elegida = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (elegida != null && mounted) setState(() => _fecha = elegida);
  }

  Future<void> _elegirHora() async {
    _soltarFoco();
    final TimeOfDay? elegida = await showTimePicker(
      context: context,
      initialTime: _hora,
    );
    if (elegida != null && mounted) setState(() => _hora = elegida);
  }

  Future<void> _editarAsistencia() async {
    _soltarFoco();
    final Set<String>? nuevos = await context.push<Set<String>>(
      Rutas.asistencia,
      extra: AsistenciaArgs(jugadores: widget.jugadores, presentes: _presentes),
    );
    if (nuevos == null || !mounted) return;
    setState(() {
      _presentes = nuevos;
      // El orden solo puede incluir a quienes asisten.
      _orden = _orden.where(nuevos.contains).toList();
    });
  }

  Future<void> _editarOrden() async {
    _soltarFoco();
    final List<String>? nuevo = await context.push<List<String>>(
      Rutas.ordenAlBat,
      extra: OrdenArgs(
        jugadores: widget.jugadores,
        presentes: _presentes,
        orden: _orden,
        maximo: _maximoBateadores,
      ),
    );
    if (nuevo != null && mounted) setState(() => _orden = nuevo);
  }

  Future<void> _guardar() async {
    final Set<FormFieldState<Object?>> invalidos = _formKey.currentState!
        .validateGranularly();
    if (invalidos.isNotEmpty) {
      setState(() => _autovalidar = AutovalidateMode.onUserInteraction);
      // Primer campo inválido en orden visual (un Set no tiene orden).
      if (ValidacionJuego.rival(_rival.text) != null) {
        _rivalFocus.requestFocus();
      } else if (!ValidacionJuego.entradasValidas(_entradas.text)) {
        _entradasFocus.requestFocus();
      } else if (!ValidacionJuego.bateadoresValidos(_bateadores.text)) {
        _bateadoresFocus.requestFocus();
      }
      return;
    }
    final int bateadores = ValidacionJuego.entero(_bateadores.text);
    final bool ok = await ref
        .read(guardarJuegoProvider.notifier)
        .guardar(
          juegoId: widget.inicial?.id,
          nombreTemporada: context.l10n.temporadaPorDefecto('${_fecha.year}'),
          datos: DatosJuego(
            rival: _rival.text.trim(),
            fechaHora: DateTime(
              _fecha.year,
              _fecha.month,
              _fecha.day,
              _hora.hour,
              _hora.minute,
            ),
            categoria: _categoria,
            tipoJuego: _tipoJuego,
            somosLocales: _somosLocales,
            lugar: _lugar.text,
            entradas: ValidacionJuego.entero(_entradas.text),
            bateadores: bateadores,
            todosLosJugadores: <String>[
              for (final Jugador j in widget.jugadores) j.id,
            ],
            presentes: _presentes,
            orden: _orden,
          ),
        );
    if (ok && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final AppLocalizations l10n = context.l10n;
    final GuardarJuegoEstado estado = ref.watch(guardarJuegoProvider);
    final bool enProceso = estado is GuardarJuegoEnProceso;
    final String? errorAccion = estado is GuardarJuegoConError
        ? l10n.errorGuardarJuego
        : null;

    final Widget separacion = SizedBox(height: tokens.space.s16);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: <Widget>[
                Expanded(
                  child: FocusTraversalGroup(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        tokens.space.s12,
                        tokens.space.s12,
                        tokens.space.s20,
                        tokens.space.s16,
                      ),
                      children: <Widget>[
                        LiqEncabezadoAtras(
                          titulo: _esEdicion
                              ? l10n.tituloEditarJuego
                              : l10n.tituloNuevoJuego,
                          etiquetaVolver: l10n.botonVolver,
                          onVolver: () => context.pop(),
                        ),
                        if (!_esEdicion)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              tokens.space.s24 + tokens.space.s16,
                              tokens.space.s4,
                              0,
                              0,
                            ),
                            child: Text(
                              l10n.subtituloNuevoJuego,
                              style: tokens.text.bodySmall,
                            ),
                          ),
                        SizedBox(height: tokens.space.s24),
                        Padding(
                          padding: EdgeInsets.only(left: tokens.space.s8),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                LiqTextField(
                                  key: const ValueKey<String>('rival-juego'),
                                  label: l10n.campoRival,
                                  controller: _rival,
                                  focusNode: _rivalFocus,
                                  validator: _validarRival,
                                  autovalidateMode: _autovalidar,
                                  keyboardType: TextInputType.name,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                  autofocus: !_esEdicion,
                                ),
                                SizedBox(height: tokens.space.s8),
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: LiqCampoSeleccion(
                                        key: const ValueKey<String>(
                                          'fecha-juego',
                                        ),
                                        label: l10n.campoFecha,
                                        value: formatearFecha(context, _fecha),
                                        icon: Icons.calendar_today_outlined,
                                        onTap: _elegirFecha,
                                      ),
                                    ),
                                    SizedBox(width: tokens.space.s12),
                                    Expanded(
                                      child: LiqCampoSeleccion(
                                        key: const ValueKey<String>(
                                          'hora-juego',
                                        ),
                                        label: l10n.campoHora,
                                        value: MaterialLocalizations.of(context)
                                            .formatTimeOfDay(
                                              _hora,
                                              alwaysUse24HourFormat:
                                                  MediaQuery.alwaysUse24HourFormatOf(
                                                    context,
                                                  ),
                                            ),
                                        icon: Icons.schedule,
                                        onTap: _elegirHora,
                                      ),
                                    ),
                                  ],
                                ),
                                separacion,
                                LiqTextField(
                                  key: const ValueKey<String>('lugar-juego'),
                                  label: l10n.campoLugar,
                                  controller: _lugar,
                                  keyboardType: TextInputType.text,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                ),
                                SizedBox(height: tokens.space.s8),
                                _Etiqueta(l10n.campoModalidad),
                                SizedBox(height: tokens.space.s8),
                                LiqSegmentedControl(
                                  options: <String>[
                                    l10n.modalidadFastpitch,
                                    l10n.modalidadSlowpitch,
                                  ],
                                  selectedIndex:
                                      _tipoJuego == TipoJuego.fastpitch ? 0 : 1,
                                  onChanged: (int i) => setState(
                                    () => _tipoJuego = i == 0
                                        ? TipoJuego.fastpitch
                                        : TipoJuego.slowpitch,
                                  ),
                                ),
                                separacion,
                                _Etiqueta(l10n.campoCategoria),
                                SizedBox(height: tokens.space.s8),
                                LiqSegmentedControl(
                                  options: <String>[
                                    l10n.categoriaTemporada,
                                    l10n.categoriaAmistoso,
                                  ],
                                  selectedIndex:
                                      _categoria == CategoriaJuego.temporada
                                      ? 0
                                      : 1,
                                  onChanged: (int i) => setState(
                                    () => _categoria = i == 0
                                        ? CategoriaJuego.temporada
                                        : CategoriaJuego.amistoso,
                                  ),
                                ),
                                separacion,
                                _Etiqueta(l10n.campoCondicion),
                                SizedBox(height: tokens.space.s8),
                                LiqSegmentedControl(
                                  options: <String>[
                                    l10n.condicionLocal,
                                    l10n.condicionVisitante,
                                  ],
                                  selectedIndex: _somosLocales ? 0 : 1,
                                  onChanged: (int i) =>
                                      setState(() => _somosLocales = i == 0),
                                ),
                                SizedBox(height: tokens.space.s24),
                                _Etiqueta(l10n.seccionReglasJuego),
                                SizedBox(height: tokens.space.s16),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Expanded(
                                      child: LiqTextField(
                                        key: const ValueKey<String>(
                                          'entradas-juego',
                                        ),
                                        label: l10n.campoEntradas,
                                        controller: _entradas,
                                        focusNode: _entradasFocus,
                                        validator: _validarEntradas,
                                        autovalidateMode: _autovalidar,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: <TextInputFormatter>[
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                          LengthLimitingTextInputFormatter(2),
                                        ],
                                        textInputAction: TextInputAction.next,
                                      ),
                                    ),
                                    SizedBox(width: tokens.space.s12),
                                    Expanded(
                                      child: LiqTextField(
                                        key: const ValueKey<String>(
                                          'bateadores-juego',
                                        ),
                                        label: l10n.campoBateadores,
                                        controller: _bateadores,
                                        focusNode: _bateadoresFocus,
                                        validator: _validarBateadores,
                                        autovalidateMode: _autovalidar,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: <TextInputFormatter>[
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                          LengthLimitingTextInputFormatter(2),
                                        ],
                                        textInputAction: TextInputAction.done,
                                        onChanged: (_) => setState(() {}),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: tokens.space.s16),
                                LiqCampoSeleccion(
                                  key: const ValueKey<String>(
                                    'fila-asistencia',
                                  ),
                                  label: l10n.filaAsistencia,
                                  value: widget.jugadores.isEmpty
                                      ? l10n.asistenciaSinJugadores
                                      : l10n.asistenciaResumen(
                                          _presentes.length,
                                          widget.jugadores.length,
                                        ),
                                  onTap: _editarAsistencia,
                                ),
                                SizedBox(height: tokens.space.s12),
                                LiqCampoSeleccion(
                                  key: const ValueKey<String>('fila-orden'),
                                  label: l10n.filaOrdenAlBat,
                                  value: l10n.ordenResumen(_orden.length),
                                  onTap: _editarOrden,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    tokens.space.s20,
                    tokens.space.s8,
                    tokens.space.s20,
                    tokens.space.s16,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (errorAccion != null) ...<Widget>[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            errorAccion,
                            style: tokens.text.bodySmall.copyWith(
                              color: tokens.colors.dangerOnTint,
                            ),
                          ),
                        ),
                        SizedBox(height: tokens.space.s8),
                      ],
                      LiqButton.primary(
                        key: const ValueKey<String>('guardar-juego'),
                        label: l10n.botonGuardarJuego,
                        onPressed: enProceso ? null : _guardar,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) =>
      Text(texto.toUpperCase(), style: context.liq.text.caption);
}
