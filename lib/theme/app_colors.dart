import 'package:material_ui/material_ui.dart';

/// Paleta de un tema. Se registra como [ThemeExtension] para que todas las
/// pantallas lean los colores del tema activo (`context.palette`).
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.dark,
    required this.background,
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.surface,
    required this.surfaceMuted,
    required this.surfaceElevated,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.accent,
    required this.accentStrong,
    required this.onAccent,
    required this.success,
    required this.warning,
    required this.border,
    required this.cardShadow,
  });

  final bool dark;
  final Color background, backgroundTop, backgroundBottom;
  final Color surface, surfaceMuted, surfaceElevated;
  final Color textPrimary, textSecondary, textDisabled;
  final Color accent, accentStrong, onAccent;
  final Color success, warning, border;
  final List<BoxShadow> cardShadow;

  Color get accentGlow => accent.withValues(alpha: .25);

  /// Tema claro «Crema editorial».
  static const crema = Palette(
    dark: false,
    background: Color(0xFFF5F3EC),
    backgroundTop: Color(0xFFFAF8F4),
    backgroundBottom: Color(0xFFF2EEE6),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEFEBE3),
    surfaceElevated: Color(0xFFFAF8F4),
    textPrimary: Color(0xFF1C1B19),
    textSecondary: Color(0xFF6F6A62),
    textDisabled: Color(0xFFBDB7AD),
    accent: Color(0xFFD9734E),
    accentStrong: Color(0xFFBE4B42),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF6B8F5A),
    warning: Color(0xFFD9734E),
    border: Color(0xFFE6E1D8),
    cardShadow: [
      BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, 8)),
    ],
  );

  /// Tema oscuro «Terminal neón».
  static const terminal = Palette(
    dark: true,
    background: Color(0xFF0A0A0A),
    backgroundTop: Color(0xFF0A0A0A),
    backgroundBottom: Color(0xFF0A0A0A),
    surface: Color(0xFF111111),
    surfaceMuted: Color(0xFF1C1C1C),
    surfaceElevated: Color(0xFF161616),
    textPrimary: Color(0xFFF2F2F2),
    textSecondary: Color(0xFF8A8A8A),
    textDisabled: Color(0xFF4A4A4A),
    accent: Color(0xFF3DF56B),
    accentStrong: Color(0xFFFF5C5C),
    onAccent: Color(0xFF0A0A0A),
    success: Color(0xFF3DF56B),
    warning: Color(0xFFF5B83D),
    border: Color(0xFF232323),
    cardShadow: [],
  );

  /// Color de cada estado de un punto (mismo en toda la app).
  Color estado(String estado) => switch (estado) {
    'Disponible' => success,
    'Poco stock' => warning,
    'Agotado' => accentStrong,
    _ => textDisabled,
  };

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(covariant Palette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      dark: t < .5 ? dark : other.dark,
      background: c(background, other.background),
      backgroundTop: c(backgroundTop, other.backgroundTop),
      backgroundBottom: c(backgroundBottom, other.backgroundBottom),
      surface: c(surface, other.surface),
      surfaceMuted: c(surfaceMuted, other.surfaceMuted),
      surfaceElevated: c(surfaceElevated, other.surfaceElevated),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textDisabled: c(textDisabled, other.textDisabled),
      accent: c(accent, other.accent),
      accentStrong: c(accentStrong, other.accentStrong),
      onAccent: c(onAccent, other.onAccent),
      success: c(success, other.success),
      warning: c(warning, other.warning),
      border: c(border, other.border),
      cardShadow: t < .5 ? cardShadow : other.cardShadow,
    );
  }
}

extension PaletteContext on BuildContext {
  Palette get palette => Theme.of(this).extension<Palette>() ?? Palette.crema;
}
