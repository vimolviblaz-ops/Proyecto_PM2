import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Fondo con el degradado vertical sutil del tema y ancho máximo legible.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.backgroundTop, p.backgroundBottom],
        ),
      ),
      child: child,
    );
  }
}

/// Centra el contenido con un ancho máximo (web y tablet).
class MaxWidth extends StatelessWidget {
  const MaxWidth({super.key, required this.child, this.width = 760});
  final Widget child;
  final double width;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: child,
    ),
  );
}

/// Etiqueta de sección en MAYÚSCULAS (claro) o mono (oscuro).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(context.type.caps(text), style: context.type.label()),
        ),
        ?trailing,
      ],
    ),
  );
}

void mostrarMensaje(
  BuildContext context,
  String texto, {
  String? accion,
  VoidCallback? onAccion,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(texto),
        action: accion == null
            ? null
            : SnackBarAction(label: accion, onPressed: onAccion ?? () {}),
      ),
    );
}

/// Tarjeta del tema: blanca con sombra suave (claro) o con borde (oscuro).
/// La sombra va por fuera del [Material] para que no oscurezca el fondo y el
/// efecto de toque se vea.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(Space.l),
    this.radius = Space.rCard,
    this.borderColor,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final double radius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, boxShadow: p.cardShadow),
      child: Material(
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: r,
          side: borderColor != null
              ? BorderSide(color: borderColor!)
              : (p.dark ? BorderSide(color: p.border) : BorderSide.none),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
