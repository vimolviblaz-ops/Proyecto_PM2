import 'package:material_ui/material_ui.dart';

/// Paleta editorial monocromática: negro tinta, blanco y grises cálidos,
/// con un verde salvia reservado para disponibilidad.
abstract final class AppColors {
  static const ink = Color(0xFF151515);
  static const green = Color(0xFF151515); // color principal de acción
  static const lime = Color(0xFFDDEBD5); // acento salvia
  static const pale = Color(0xFFF2F1EE); // fondo de fotos y tarjetas
  static const canvas = Colors.white;
  static const muted = Color(0xFF6E6B66);
  static const line = Color(0xFFE3E1DC);
  static const dark = Color(0xFF161616);
  static const darkSurface = Color(0xFF242424);
  static const darkLine = Color(0xFF3A3A3A);
  static const ok = Color(0xFF2E6A3A);
  static const okSurface = Color(0xFFE4F0DF);
}

/// Etiqueta pequeña en mayúsculas con tracking amplio.
TextStyle capsStyle({
  double size = 11,
  Color color = AppColors.ink,
  FontWeight weight = FontWeight.w600,
}) => TextStyle(
  fontFamily: 'Manrope',
  fontSize: size,
  fontWeight: weight,
  letterSpacing: size * .12,
  color: color,
  height: 1.3,
);

const _radius = 6.0;

ThemeData appTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.ink,
    primary: AppColors.ink,
    onPrimary: Colors.white,
    secondary: AppColors.muted,
    surface: Colors.white,
    onSurface: AppColors.ink,
    outline: AppColors.line,
    outlineVariant: AppColors.line,
  ),
  scaffoldBackgroundColor: AppColors.canvas,
  fontFamily: 'Manrope',
  dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1),
  textTheme: const TextTheme(
    headlineLarge: TextStyle(
      fontSize: 28,
      height: 1.15,
      fontWeight: FontWeight.w600,
      letterSpacing: -.6,
      color: AppColors.ink,
    ),
    headlineSmall: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w600,
      letterSpacing: -.3,
      color: AppColors.ink,
    ),
    titleLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    ),
    titleMedium: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    ),
    bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: AppColors.ink),
    bodySmall: TextStyle(fontSize: 12, height: 1.4, color: AppColors.muted),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppColors.pale,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(_radius),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(_radius),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(_radius),
      borderSide: const BorderSide(color: AppColors.ink),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.ink,
      foregroundColor: Colors.white,
      minimumSize: const Size(48, 52),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_radius),
      ),
      textStyle: capsStyle(size: 13, color: Colors.white),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.ink,
      minimumSize: const Size(48, 48),
      side: const BorderSide(color: AppColors.ink),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_radius),
      ),
      textStyle: capsStyle(size: 12),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.ink,
      textStyle: capsStyle(size: 12),
    ),
  ),
  chipTheme: const ChipThemeData(
    backgroundColor: Colors.white,
    selectedColor: AppColors.ink,
    side: BorderSide(color: AppColors.line),
    shape: StadiumBorder(),
    labelStyle: TextStyle(fontSize: 13, color: AppColors.ink),
    secondaryLabelStyle: TextStyle(fontSize: 13, color: Colors.white),
    checkmarkColor: Colors.white,
  ),
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: AppColors.ink,
    foregroundColor: Colors.white,
    elevation: 2,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_radius)),
    extendedTextStyle: capsStyle(size: 12, color: Colors.white),
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    indicatorColor: Colors.transparent,
    height: 64,
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => capsStyle(
        size: 10,
        color: states.contains(WidgetState.selected)
            ? AppColors.ink
            : AppColors.muted,
      ),
    ),
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        size: 22,
        color: states.contains(WidgetState.selected)
            ? AppColors.ink
            : AppColors.muted,
      ),
    ),
  ),
  navigationRailTheme: NavigationRailThemeData(
    backgroundColor: Colors.white,
    indicatorColor: AppColors.pale,
    selectedLabelTextStyle: capsStyle(size: 10),
    unselectedLabelTextStyle: capsStyle(size: 10, color: AppColors.muted),
    selectedIconTheme: const IconThemeData(color: AppColors.ink),
    unselectedIconTheme: const IconThemeData(color: AppColors.muted),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  ),
  appBarTheme: AppBarTheme(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    foregroundColor: AppColors.ink,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: true,
    titleTextStyle: capsStyle(size: 12),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppColors.ink,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_radius)),
  ),
);

/// Variante oscura para la bienvenida y el acceso.
ThemeData appDarkTheme() {
  final base = appTheme();
  const underline = UnderlineInputBorder(
    borderSide: BorderSide(color: AppColors.darkLine),
  );
  return base.copyWith(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.ink,
      brightness: Brightness.dark,
      primary: Colors.white,
      onPrimary: AppColors.ink,
      surface: AppColors.dark,
      onSurface: Colors.white,
      error: const Color(0xFFFF9C8F),
    ),
    textTheme: base.textTheme.apply(
      bodyColor: Colors.white,
      displayColor: Colors.white,
    ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: AppColors.dark,
      foregroundColor: Colors.white,
      titleTextStyle: capsStyle(size: 12, color: Colors.white),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: false,
      border: underline,
      enabledBorder: underline,
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: Colors.white),
      ),
      labelStyle: TextStyle(color: Color(0xFFA9A7A2), fontSize: 13),
      floatingLabelStyle: TextStyle(color: Colors.white),
      helperStyle: TextStyle(color: Color(0xFF8D8B86)),
      contentPadding: EdgeInsets.symmetric(vertical: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFFF2F1EE),
        foregroundColor: AppColors.ink,
        disabledBackgroundColor: AppColors.darkSurface,
        minimumSize: const Size(48, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        textStyle: capsStyle(size: 12),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 50),
        side: const BorderSide(color: Color(0xFF5A5A5A)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        textStyle: capsStyle(size: 12, color: Colors.white),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Colors.white,
        textStyle: capsStyle(size: 11, color: Colors.white),
      ),
    ),
    iconTheme: const IconThemeData(color: Colors.white),
  );
}
