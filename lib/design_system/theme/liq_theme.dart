import 'package:flutter/material.dart';

import '../tokens/liq_tokens.dart';

/// Tema oscuro de LineupIQ sobre Material 3.
///
/// El `ColorScheme` se arma a mano desde los tokens (no `fromSeed`), se
/// desactiva el tinte de superficie y los efectos de tinta de Material: toda
/// pulsación pasa por `LiqPressable`.
ThemeData buildLiqTheme() {
  final LiqTokens tokens = LiqTokens.dark;
  final c = tokens.colors;
  final t = tokens.text;

  final ColorScheme scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: c.accent,
    onPrimary: c.onAccent,
    secondary: c.surfaceAlt,
    onSecondary: c.textPrimary,
    tertiary: c.success,
    onTertiary: c.onAccent,
    error: c.danger,
    onError: c.onAccent,
    surface: c.background,
    onSurface: c.textPrimary,
    onSurfaceVariant: c.textMuted,
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: c.background,
    surfaceContainerLow: c.surface,
    surfaceContainer: c.surface,
    surfaceContainerHigh: c.surfaceAlt,
    surfaceContainerHighest: c.surfaceAlt,
    outline: c.border,
    outlineVariant: c.border,
    shadow: Colors.black,
    scrim: Colors.black,
  );

  final TextTheme textTheme = TextTheme(
    displayLarge: t.display,
    displayMedium: t.display,
    displaySmall: t.h1,
    headlineLarge: t.h1,
    headlineMedium: t.h1,
    headlineSmall: t.h2,
    titleLarge: t.h2,
    titleMedium: t.bodyStrong,
    titleSmall: t.label,
    bodyLarge: t.body,
    bodyMedium: t.body,
    bodySmall: t.bodySmall,
    labelLarge: t.label,
    labelMedium: t.label,
    labelSmall: t.caption,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.background,
    canvasColor: c.background,
    textTheme: textTheme,
    primaryTextTheme: textTheme,
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    dividerColor: c.border,
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: c.textPrimary, size: 24),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.accent,
      selectionColor: c.accentTint,
      selectionHandleColor: c.accent,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: c.surfaceAlt,
      headerForegroundColor: c.textPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: tokens.radius.all(tokens.radius.xl),
        side: BorderSide(color: c.border),
      ),
      dayForegroundColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> s) =>
            s.contains(WidgetState.selected) ? c.onAccent : c.textPrimary,
      ),
      dayBackgroundColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> s) =>
            s.contains(WidgetState.selected) ? c.accent : Colors.transparent,
      ),
      todayForegroundColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> s) =>
            s.contains(WidgetState.selected) ? c.onAccent : c.accent,
      ),
      todayBorder: BorderSide(color: c.accent),
      yearForegroundColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> s) =>
            s.contains(WidgetState.selected) ? c.onAccent : c.textPrimary,
      ),
      yearBackgroundColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> s) =>
            s.contains(WidgetState.selected) ? c.accent : Colors.transparent,
      ),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: c.surface,
      dialBackgroundColor: c.surfaceAlt,
      dialHandColor: c.accent,
      dialTextColor: WidgetStateColor.resolveWith(
        (Set<WidgetState> s) =>
            s.contains(WidgetState.selected) ? c.onAccent : c.textPrimary,
      ),
      hourMinuteColor: WidgetStateColor.resolveWith(
        (Set<WidgetState> s) =>
            s.contains(WidgetState.selected) ? c.accent : c.surfaceAlt,
      ),
      hourMinuteTextColor: WidgetStateColor.resolveWith(
        (Set<WidgetState> s) =>
            s.contains(WidgetState.selected) ? c.onAccent : c.textPrimary,
      ),
      dayPeriodColor: WidgetStateColor.resolveWith(
        (Set<WidgetState> s) =>
            s.contains(WidgetState.selected) ? c.accent : Colors.transparent,
      ),
      dayPeriodTextColor: WidgetStateColor.resolveWith(
        (Set<WidgetState> s) =>
            s.contains(WidgetState.selected) ? c.onAccent : c.textMuted,
      ),
      entryModeIconColor: c.textMuted,
      shape: RoundedRectangleBorder(
        borderRadius: tokens.radius.all(tokens.radius.xl),
        side: BorderSide(color: c.border),
      ),
    ),
    extensions: <ThemeExtension<dynamic>>[tokens],
  );
}
