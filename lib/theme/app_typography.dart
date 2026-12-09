import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Tipografías de AbastoZona. Las fuentes van incluidas en assets/fonts (en
/// lugar de descargarse con google_fonts) para que la app funcione sin red.
///
/// Las fuentes son variables: además de [FontWeight] se fija el eje `wght`
/// para que el grosor sea exacto en Android, web y escritorio.
abstract final class AppFonts {
  static const lora = 'Lora';
  static const unbounded = 'Unbounded';
  static const inter = 'Inter';
  static const interTight = 'InterTight';
  static const mono = 'JetBrainsMono';
  static const bebas = 'BebasNeue';
}

TextStyle _f(
  String family,
  double size,
  double weight, {
  double? height,
  double? spacing,
  Color? color,
  FontStyle? style,
}) => TextStyle(
  fontFamily: family,
  fontSize: size,
  fontWeight: FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
  fontVariations: [FontVariation('wght', weight)],
  height: height,
  letterSpacing: spacing,
  color: color,
  fontStyle: style,
);

/// Estilos por rol, según el tema activo.
class AppType {
  const AppType(this.p);
  final Palette p;

  /// Título principal de pantalla: Lora (claro) / Unbounded (oscuro).
  TextStyle display([double? size]) => p.dark
      ? _f(
          AppFonts.unbounded,
          size ?? 30,
          750,
          height: 1.05,
          spacing: -.5,
          color: p.textPrimary,
        )
      : _f(
          AppFonts.lora,
          size ?? 31,
          600,
          height: 1.15,
          spacing: -.3,
          color: p.textPrimary,
        );

  /// Palabra gigante en mayúsculas (Inter Tight 900).
  TextStyle hero([double size = 56]) => _f(
    AppFonts.interTight,
    size,
    900,
    height: .95,
    spacing: -1,
    color: p.textPrimary,
  );

  TextStyle body([double size = 15, double weight = 400]) =>
      _f(AppFonts.inter, size, weight, height: 1.45, color: p.textPrimary);

  TextStyle secondary([double size = 13]) =>
      body(size).copyWith(color: p.textSecondary);

  /// Etiquetas y chips: Inter MAYÚSCULAS (claro) / mono minúsculas (oscuro).
  /// Usa [label] con [caps] para transformar el texto.
  TextStyle label({Color? color, double? size}) => p.dark
      ? _f(
          AppFonts.mono,
          size ?? 12,
          500,
          spacing: .2,
          color: color ?? p.textSecondary,
          height: 1.3,
        )
      : _f(
          AppFonts.inter,
          size ?? 10.5,
          700,
          spacing: 1.2,
          color: color ?? p.textSecondary,
          height: 1.3,
        );

  String caps(String text) => p.dark ? text.toLowerCase() : text.toUpperCase();

  TextStyle mono([double size = 12, double weight = 500]) =>
      _f(AppFonts.mono, size, weight, color: p.textSecondary, height: 1.3);

  /// Números grandes (contadores).
  TextStyle number([double size = 44]) =>
      _f(AppFonts.mono, size, 700, color: p.textPrimary, height: 1);

  TextStyle sticker([double size = 26]) =>
      _f(AppFonts.bebas, size, 400, spacing: 1, color: p.onAccent, height: 1);

  /// Nombre de punto / tarjetas.
  TextStyle cardTitle([double size = 17]) => p.dark
      ? _f(AppFonts.mono, size - 2, 600, color: p.textPrimary, height: 1.25)
      : _f(AppFonts.lora, size, 600, color: p.textPrimary, height: 1.25);

  TextStyle quote() => _f(
    AppFonts.lora,
    15,
    450,
    style: FontStyle.italic,
    color: p.textPrimary,
    height: 1.4,
  );

  TextStyle button() => _f(AppFonts.inter, 16, 600, height: 1.2);
}

extension TypeContext on BuildContext {
  AppType get type => AppType(palette);
}

TextTheme buildTextTheme(Palette p) {
  final t = AppType(p);
  return TextTheme(
    displayLarge: t.hero(),
    headlineLarge: t.display(),
    headlineMedium: t.display(26),
    headlineSmall: t.display(22),
    titleLarge: t.cardTitle(20),
    titleMedium: t.body(16, 600),
    titleSmall: t.body(14, 600),
    bodyLarge: t.body(16),
    bodyMedium: t.body(15),
    bodySmall: t.secondary(13),
    labelLarge: t.button(),
    labelMedium: t.label(),
    labelSmall: t.label(),
  );
}
