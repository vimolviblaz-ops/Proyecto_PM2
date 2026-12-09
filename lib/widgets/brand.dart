import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'motion.dart';

/// Logotipo tipográfico: el nombre en mayúsculas con tracking amplio.
class Wordmark extends StatelessWidget {
  const Wordmark({
    super.key,
    this.size = 15,
    this.color = AppColors.ink,
    this.centered = false,
  });
  final double size;
  final Color color;

  /// Compensa el tracking final para que el texto quede ópticamente centrado.
  final bool centered;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: centered ? size * .32 : 0),
    child: _texto(),
  );

  Widget _texto() => Text(
    'ABASTOZONA',
    semanticsLabel: 'AbastoZona',
    maxLines: 1,
    softWrap: false,
    overflow: TextOverflow.fade,
    style: TextStyle(
      fontFamily: 'Manrope',
      fontSize: size,
      fontWeight: FontWeight.w500,
      letterSpacing: size * .32,
      color: color,
      height: 1,
    ),
  );
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.light = false, this.onTap});
  final bool light;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(4),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Wordmark(size: 17, color: light ? Colors.white : AppColors.ink),
    ),
  );
}

/// Texto pequeño en mayúsculas, la voz de las etiquetas de la interfaz.
class Caps extends StatelessWidget {
  const Caps(
    this.text, {
    super.key,
    this.size = 11,
    this.color = AppColors.ink,
    this.weight = FontWeight.w600,
    this.underline = false,
  });
  final String text;
  final double size;
  final Color color;
  final FontWeight weight;
  final bool underline;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: capsStyle(size: size, color: color, weight: weight).copyWith(
      decoration: underline ? TextDecoration.underline : null,
      decorationColor: color,
    ),
  );
}

String fotoInsumo(String tipo) => switch (tipo) {
  'Garrafa GLP' => 'assets/photos/gas.jpg',
  'Agua' => 'assets/photos/water.jpg',
  'Todos' => 'assets/photos/market.jpg',
  _ => 'assets/photos/groceries.jpg',
};

class Foto extends StatelessWidget {
  const Foto(
    this.asset, {
    super.key,
    this.alignment = Alignment.center,
    this.label,
  });
  final String asset;
  final Alignment alignment;
  final String? label;
  @override
  Widget build(BuildContext context) => Image.asset(
    asset,
    fit: BoxFit.cover,
    width: double.infinity,
    height: double.infinity,
    alignment: alignment,
    excludeFromSemantics: label == null,
    semanticLabel: label,
    errorBuilder: (_, error, stack) => const ColoredBox(
      color: AppColors.pale,
      child: Center(
        child: Icon(
          Icons.storefront_outlined,
          color: AppColors.muted,
          size: 44,
        ),
      ),
    ),
  );
}

class PhotoHover extends StatefulWidget {
  const PhotoHover({super.key, required this.child});
  final Widget child;
  @override
  State<PhotoHover> createState() => _PhotoHoverState();
}

class _PhotoHoverState extends State<PhotoHover> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hover = true),
    onExit: (_) => setState(() => _hover = false),
    child: ClipRect(
      child: AnimatedScale(
        scale: _hover ? 1.035 : 1,
        duration: motionDuration(context, 650),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    ),
  );
}

/// Banner fotográfico con el título centrado en mayúsculas.
class CategoryBanner extends StatelessWidget {
  const CategoryBanner({
    super.key,
    required this.tipo,
    required this.title,
    this.subtitle,
    this.onTap,
    this.selected = false,
    this.titleSize = 19,
  });
  final String tipo, title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool selected;
  final double titleSize;
  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    selected: selected,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Material(
        color: AppColors.dark,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PhotoHover(child: Foto(fotoInsumo(tipo))),
              const DecoratedBox(
                decoration: BoxDecoration(color: Color(0x66000000)),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: LayoutBuilder(
                  builder: (context, box) => FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: box.maxWidth),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title.toUpperCase(),
                            textAlign: TextAlign.center,
                            style: capsStyle(
                              size: titleSize,
                              color: Colors.white,
                              weight: FontWeight.w700,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              subtitle!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (selected)
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 10,
                  child: Center(
                    child: Container(width: 26, height: 2, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Franja negra con un mensaje y un enlace subrayado.
class InfoStrip extends StatelessWidget {
  const InfoStrip({super.key, required this.text, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.ink,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    child: Row(
      children: [
        Expanded(child: Caps(text, size: 10, color: Colors.white)),
        if (action != null)
          InkWell(
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: Caps(
                action!,
                size: 10,
                color: Colors.white,
                underline: true,
              ),
            ),
          ),
      ],
    ),
  );
}

/// Botón pequeño con contorno en forma de píldora.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.filled = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool filled;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(44, 34),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      shape: const StadiumBorder(),
      backgroundColor: filled ? AppColors.ink : null,
      foregroundColor: filled ? Colors.white : AppColors.ink,
      side: const BorderSide(color: AppColors.ink),
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 14), const SizedBox(width: 5)],
        Flexible(
          child: Text(
            label.toUpperCase(),
            style: capsStyle(
              size: 10,
              color: filled ? Colors.white : AppColors.ink,
            ),
          ),
        ),
      ],
    ),
  );
}
