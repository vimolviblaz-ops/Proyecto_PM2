import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';

export 'app_colors.dart';
export 'app_motion.dart';
export 'app_typography.dart';

/// Espaciado (rejilla de 4 pt) y radios.
abstract final class Space {
  static const xs = 4.0, s = 8.0, m = 12.0, l = 16.0, xl = 24.0, xxl = 32.0;
  static const screen = 24.0;
  static const rCard = 16.0, rButton = 14.0, rWindow = 14.0, rRow = 8.0;
}

ThemeData buildTheme(Palette p) {
  final t = AppType(p);
  final scheme = ColorScheme(
    brightness: p.dark ? Brightness.dark : Brightness.light,
    primary: p.accent,
    onPrimary: p.onAccent,
    secondary: p.accentStrong,
    onSecondary: p.onAccent,
    error: p.accentStrong,
    onError: p.onAccent,
    surface: p.surface,
    onSurface: p.textPrimary,
    onSurfaceVariant: p.textSecondary,
    outline: p.border,
    outlineVariant: p.border,
    surfaceContainerHighest: p.surfaceMuted,
    surfaceContainerHigh: p.surfaceElevated,
    surfaceContainer: p.surfaceElevated,
    surfaceContainerLow: p.surface,
    inverseSurface: p.textPrimary,
    onInverseSurface: p.background,
  );
  OutlineInputBorder borde(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(Space.rButton),
    borderSide: BorderSide(color: c, width: w),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: scheme.brightness,
    scaffoldBackgroundColor: p.background,
    canvasColor: p.background,
    fontFamily: AppFonts.inter,
    textTheme: buildTextTheme(p),
    extensions: [p],
    // En hostings que no sirven archivos .frag (vista previa web) se compila
    // con --dart-define=SIN_SHADERS=true y se usa la onda clásica.
    splashFactory: const bool.fromEnvironment('SIN_SHADERS')
        ? InkRipple.splashFactory
        : InkSparkle.splashFactory,
    dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: p.textPrimary, size: 20),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: p.textPrimary,
      elevation: 0,
      systemOverlayStyle: p.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    ),
    cardTheme: CardThemeData(
      color: p.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Space.rCard),
        side: p.dark ? BorderSide(color: p.border) : BorderSide.none,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: t.secondary(15).copyWith(color: p.textDisabled),
      labelStyle: t.secondary(14),
      floatingLabelStyle: t.label(color: p.accent),
      errorStyle: t.secondary(12).copyWith(color: p.accentStrong),
      border: borde(p.border),
      enabledBorder: borde(p.border),
      focusedBorder: borde(p.accent, 1.4),
      errorBorder: borde(p.accentStrong),
      focusedErrorBorder: borde(p.accentStrong, 1.4),
      prefixIconColor: p.textSecondary,
      suffixIconColor: p.textSecondary,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        minimumSize: const Size.fromHeight(52),
        elevation: 0,
        textStyle: t.button(),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Space.rButton),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        minimumSize: const Size(48, 52),
        textStyle: t.button(),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Space.rButton),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.textPrimary,
        minimumSize: const Size(48, 52),
        side: BorderSide(color: p.border),
        textStyle: t.button(),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Space.rButton),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.accent,
        textStyle: t.body(14, 600),
        minimumSize: const Size(48, 44),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.surface,
      selectedColor: p.accent,
      side: BorderSide(color: p.border),
      labelStyle: t.body(13, 500),
      shape: const StadiumBorder(),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.dark ? p.surfaceElevated : p.textPrimary,
      contentTextStyle: t
          .body(14)
          .copyWith(color: p.dark ? p.textPrimary : p.background),
      actionTextColor: p.accent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Space.rButton),
        side: p.dark ? BorderSide(color: p.border) : BorderSide.none,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.background,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: Colors.black.withValues(alpha: .4),
      showDragHandle: true,
      dragHandleColor: p.border,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: p.accent.withValues(alpha: p.dark ? .18 : .14),
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => t.label(
          color: s.contains(WidgetState.selected)
              ? p.textPrimary
              : p.textSecondary,
          size: p.dark ? 11 : 9.5,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? p.accent : p.textSecondary,
          size: 22,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: p.surface,
      indicatorColor: p.accent.withValues(alpha: p.dark ? .18 : .14),
      selectedIconTheme: IconThemeData(color: p.accent),
      unselectedIconTheme: IconThemeData(color: p.textSecondary),
      selectedLabelTextStyle: t.label(color: p.textPrimary),
      unselectedLabelTextStyle: t.label(),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? p.onAccent : p.textSecondary,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? p.accent : p.surfaceMuted,
      ),
      trackOutlineColor: WidgetStatePropertyAll(p.border),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.accent),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: t.display(22),
      contentTextStyle: t.body(15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Space.rCard),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.accent,
      selectionColor: p.accent.withValues(alpha: .3),
      selectionHandleColor: p.accent,
    ),
  );
}
