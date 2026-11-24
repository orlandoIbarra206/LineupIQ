import 'package:flutter/material.dart';

import '../design_system.dart';

/// Catálogo interno del sistema de diseño. Solo se muestra en modo debug.
///
/// Todas las cifras, nombres y equipos de esta pantalla son EJEMPLOS para ver
/// los componentes; no son datos de la aplicación.
class ComponentGallery extends StatefulWidget {
  const ComponentGallery({super.key});

  @override
  State<ComponentGallery> createState() => _ComponentGalleryState();
}

class _ComponentGalleryState extends State<ComponentGallery> {
  final TextEditingController _campo = TextEditingController(text: 'Ejemplo');

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  int _segment = 0;
  int _nav = 0;
  int? _result = 0;
  int _outs = 2;
  final Set<LiqBase> _runners = <LiqBase>{LiqBase.first, LiqBase.third};

  static const List<LiqNavItem> _navItems = <LiqNavItem>[
    LiqNavItem(icon: Icons.home_outlined, label: 'Inicio'),
    LiqNavItem(icon: Icons.sports_baseball_outlined, label: 'Juegos'),
    LiqNavItem(icon: Icons.groups_outlined, label: 'Equipo'),
    LiqNavItem(icon: Icons.bar_chart_outlined, label: 'Stats'),
    LiqNavItem(icon: Icons.format_list_numbered, label: 'Lineup'),
  ];

  static const List<LiqResultOption> _results = <LiqResultOption>[
    LiqResultOption(label: '1B', semanticLabel: 'Sencillo'),
    LiqResultOption(label: '2B', semanticLabel: 'Doble'),
    LiqResultOption(label: '3B', semanticLabel: 'Triple'),
    LiqResultOption(label: 'HR', semanticLabel: 'Jonrón'),
    LiqResultOption(label: 'BB', semanticLabel: 'Base por bolas'),
    LiqResultOption(label: 'K', semanticLabel: 'Ponche'),
    LiqResultOption(label: 'Out', semanticLabel: 'Out'),
    LiqResultOption(label: 'Error', semanticLabel: 'Error'),
  ];

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final double gap = tokens.space.s24;

    return Scaffold(
      bottomNavigationBar: LiqNavBar(
        items: _navItems,
        currentIndex: _nav,
        onTap: (int i) => setState(() => _nav = i),
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                tokens.space.s20,
                tokens.space.s24,
                tokens.space.s20,
                tokens.space.s32,
              ),
              children: <Widget>[
                Text('Sistema de diseño', style: tokens.text.h1),
                SizedBox(height: tokens.space.s8),
                Text(
                  'Catálogo interno (solo debug). Todas las cifras y nombres '
                  'son ejemplos para ver los componentes, no datos reales.',
                  style: tokens.text.bodySmall,
                ),
                SizedBox(height: gap),
                const _Section('Color', child: _Swatches()),
                _Section('Tipografía', child: _TypeSpecimens(tokens: tokens)),
                _Section(
                  'Botones',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      LiqButton.primary(
                        label: 'Guardar juego',
                        onPressed: () {},
                      ),
                      SizedBox(height: tokens.space.s12),
                      LiqButton.secondary(
                        label: 'Comparar con otro jugador',
                        onPressed: () {},
                      ),
                      SizedBox(height: tokens.space.s12),
                      LiqButton.primary(
                        label: 'Deshabilitado',
                        onPressed: null,
                      ),
                      SizedBox(height: tokens.space.s12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: LiqButton.secondary(
                          label: 'Con ícono',
                          icon: Icons.add,
                          expanded: false,
                          onPressed: () {},
                        ),
                      ),
                      SizedBox(height: tokens.space.s12),
                      LiqButton.danger(
                        label: 'Eliminar jugador',
                        icon: Icons.delete_outline,
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
                _Section(
                  'Campo y selector de opciones',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      LiqTextField(label: 'Nombre', controller: _campo),
                      LiqTextField(
                        label: 'Con error',
                        controller: _campo,
                        forceErrorText: 'Así se ve un mensaje de error.',
                      ),
                      LiqSelectorOpciones<int>(
                        etiqueta: 'Posición',
                        initialValue: 1,
                        opciones: const <LiqOpcion<int>>[
                          LiqOpcion<int>(valor: 0, etiqueta: 'Pitcher'),
                          LiqOpcion<int>(valor: 1, etiqueta: 'Catcher'),
                          LiqOpcion<int>(valor: 2, etiqueta: 'Shortstop'),
                        ],
                      ),
                    ],
                  ),
                ),
                _Section(
                  'Estado vacío',
                  child: LiqCard(
                    child: LiqEmptyState(
                      icon: Icons.groups_outlined,
                      title: 'Tu equipo no tiene jugadores',
                      message: 'Agrega a tu plantilla para armar el orden.',
                      action: LiqButton.primary(
                        label: 'Agregar jugador',
                        icon: Icons.add,
                        expanded: false,
                        onPressed: () {},
                      ),
                    ),
                  ),
                ),
                _Section(
                  'Pills de estado',
                  child: Wrap(
                    spacing: tokens.space.s8,
                    runSpacing: tokens.space.s8,
                    children: const <Widget>[
                      LiqStatusPill(label: 'Ganado', tone: LiqPillTone.success),
                      LiqStatusPill(label: 'Perdido', tone: LiqPillTone.danger),
                      LiqStatusPill(
                        label: 'En turno',
                        tone: LiqPillTone.accent,
                      ),
                      LiqStatusPill(
                        label: 'Programado',
                        tone: LiqPillTone.neutral,
                      ),
                    ],
                  ),
                ),
                _Section(
                  'Control segmentado',
                  child: LiqSegmentedControl(
                    options: const <String>['Temporada', 'Amistosos'],
                    selectedIndex: _segment,
                    onChanged: (int i) => setState(() => _segment = i),
                  ),
                ),
                _Section(
                  'Tarjetas de métrica',
                  child: Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const Expanded(
                            child: LiqMetricCard(label: 'AVG', value: '.312'),
                          ),
                          SizedBox(width: tokens.space.s12),
                          const Expanded(
                            child: LiqMetricCard(label: 'OBP', value: '.405'),
                          ),
                        ],
                      ),
                      SizedBox(height: tokens.space.s12),
                      Row(
                        children: <Widget>[
                          const Expanded(
                            child: LiqMetricCard(
                              label: 'SLG',
                              value: '.498',
                              emphasis: LiqMetricEmphasis.value,
                            ),
                          ),
                          SizedBox(width: tokens.space.s12),
                          const Expanded(
                            child: LiqMetricCard(
                              label: 'OPS',
                              value: '.903',
                              emphasis: LiqMetricEmphasis.tinted,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: tokens.space.s12),
                      const Row(
                        children: <Widget>[
                          Expanded(
                            child: LiqMetricCard(label: 'AVG', value: '—'),
                          ),
                          Expanded(child: SizedBox.shrink()),
                        ],
                      ),
                    ],
                  ),
                ),
                _Section(
                  'Tarjeta y filas de lista',
                  child: LiqCard(
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.space.s16,
                      vertical: tokens.space.s4,
                    ),
                    child: Column(
                      children: <Widget>[
                        LiqPlayerRow(
                          name: 'Jugador Ejemplo',
                          subtitle: 'Shortstop · #7',
                          trailing: '.438',
                          highlightTrailing: true,
                          onTap: () {},
                        ),
                        LiqPlayerRow(
                          name: 'Otra Persona',
                          subtitle: 'Jardinero central · #12',
                          trailing: '.301',
                          onTap: () {},
                        ),
                        const LiqPlayerRow(
                          name: 'Sin Datos',
                          subtitle: 'Pitcher · #1',
                          trailing: '—',
                          showDivider: false,
                        ),
                      ],
                    ),
                  ),
                ),
                _Section(
                  'Captura: outs, diamante y resultados',
                  child: LiqCard(
                    child: Column(
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text('Entrada 4, alta', style: tokens.text.h2),
                            LiqOutsIndicator(outs: _outs),
                          ],
                        ),
                        SizedBox(height: tokens.space.s12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              'Local 5 – Visitante 3',
                              style: tokens.text.figureM,
                            ),
                            LiqButton.secondary(
                              label: 'Out +1',
                              expanded: false,
                              onPressed: () =>
                                  setState(() => _outs = (_outs + 1) % 4),
                            ),
                          ],
                        ),
                        SizedBox(height: tokens.space.s16),
                        LiqDiamond(
                          occupied: _runners,
                          onBaseTap: (LiqBase b) => setState(() {
                            if (!_runners.remove(b)) _runners.add(b);
                          }),
                        ),
                        SizedBox(height: tokens.space.s8),
                        Text(
                          'Toca una base para poner o quitar un corredor.',
                          style: tokens.text.bodySmall,
                        ),
                        SizedBox(height: tokens.space.s16),
                        LiqResultGrid(
                          options: _results,
                          selectedIndex: _result,
                          onSelected: (int i) => setState(() => _result = i),
                        ),
                        SizedBox(height: tokens.space.s12),
                        LiqButton.secondary(
                          label: 'Deshacer último turno',
                          icon: Icons.undo,
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ),
                ),
                _Section(
                  'Gráfica de línea',
                  child: LiqCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text('AVG por semana', style: tokens.text.h2),
                            const LiqStatusPill(
                              label: '+.024',
                              tone: LiqPillTone.success,
                            ),
                          ],
                        ),
                        SizedBox(height: tokens.space.s12),
                        const LiqLineChart(
                          values: <double>[.250, .271, .264, .290, .301, .312],
                          xLabels: <String>['S1', 'S2', 'S3', 'S4', 'S5', 'S6'],
                          semanticLabel:
                              'Ejemplo: AVG por semana, de .250 a .312',
                        ),
                      ],
                    ),
                  ),
                ),
                _Section('Espaciado y radios', child: _Scales(tokens: tokens)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, {required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    return Padding(
      padding: EdgeInsets.only(bottom: tokens.space.s32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title.toUpperCase(), style: tokens.text.caption),
          SizedBox(height: tokens.space.s12),
          child,
        ],
      ),
    );
  }
}

class _Swatches extends StatelessWidget {
  const _Swatches();

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final LiqColors c = tokens.colors;
    final List<(String, Color)> swatches = <(String, Color)>[
      ('background', c.background),
      ('surface', c.surface),
      ('surfaceAlt', c.surfaceAlt),
      ('border', c.border),
      ('textPrimary', c.textPrimary),
      ('textMuted', c.textMuted),
      ('accent', c.accent),
      ('onAccent', c.onAccent),
      ('success', c.success),
      ('danger', c.danger),
    ];

    return Wrap(
      spacing: tokens.space.s12,
      runSpacing: tokens.space.s12,
      children: <Widget>[
        for (final (String name, Color color) in swatches)
          SizedBox(
            width: 100,
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: tokens.radius.all(tokens.radius.sm),
                      border: Border.all(color: c.border),
                    ),
                    child: const SizedBox(height: 44, width: double.infinity),
                  ),
                  SizedBox(height: tokens.space.s4),
                  Text(name, style: tokens.text.bodySmall),
                  Text(
                    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0')}',
                    style: tokens.text.bodySmall,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _TypeSpecimens extends StatelessWidget {
  const _TypeSpecimens({required this.tokens});

  final LiqTokens tokens;

  @override
  Widget build(BuildContext context) {
    final LiqTextStyles t = tokens.text;
    final List<(String, TextStyle, String)> rows =
        <(String, TextStyle, String)>[
          ('display · Fraunces 34/500', t.display, '.312'),
          ('h1 · Fraunces 26/400', t.h1, 'Nuevo juego'),
          ('h2 · Fraunces 19/600', t.h2, 'Último juego'),
          ('body · Manrope 15/400', t.body, 'Configura el próximo encuentro'),
          ('label · Manrope 13/700', t.label, 'Guardar juego'),
          ('caption · Manrope 11/500', t.caption, 'PRÓXIMO JUEGO'),
          ('cifras tabulares · Manrope', t.tabular(t.body), '1111  0000  8888'),
        ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final (String name, TextStyle style, String sample) in rows) ...[
          Text(name, style: t.bodySmall),
          SizedBox(height: tokens.space.s4),
          Text(sample, style: style),
          SizedBox(height: tokens.space.s16),
        ],
      ],
    );
  }
}

class _Scales extends StatelessWidget {
  const _Scales({required this.tokens});

  final LiqTokens tokens;

  @override
  Widget build(BuildContext context) {
    final LiqSpacing s = tokens.space;
    final LiqRadius r = tokens.radius;
    final List<(String, double)> spaces = <(String, double)>[
      ('4', s.s4),
      ('8', s.s8),
      ('12', s.s12),
      ('16', s.s16),
      ('20', s.s20),
      ('24', s.s24),
      ('32', s.s32),
      ('40', s.s40),
    ];
    final List<(String, double)> radii = <(String, double)>[
      ('xs 4', r.xs),
      ('sm 10', r.sm),
      ('md 14', r.md),
      ('lg 16', r.lg),
      ('xl 20', r.xl),
      ('pill', r.pill),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final (String name, double v) in spaces)
          Padding(
            padding: EdgeInsets.only(bottom: tokens.space.s4),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 32,
                  child: Text(name, style: tokens.text.bodySmall),
                ),
                Container(width: v * 4, height: 8, color: tokens.colors.accent),
              ],
            ),
          ),
        SizedBox(height: tokens.space.s16),
        Wrap(
          spacing: tokens.space.s12,
          runSpacing: tokens.space.s12,
          children: <Widget>[
            for (final (String name, double v) in radii)
              Column(
                children: <Widget>[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: tokens.colors.surfaceAlt,
                      border: Border.all(color: tokens.colors.border),
                      borderRadius: BorderRadius.circular(v),
                    ),
                    child: const SizedBox(width: 56, height: 40),
                  ),
                  SizedBox(height: tokens.space.s4),
                  Text(name, style: tokens.text.bodySmall),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
