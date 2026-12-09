import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../effects/micro.dart';

/// Rótulo inclinado (-6°) tipo "¡GRACIAS!" que aparece con pop.
class Sticker extends StatelessWidget {
  const Sticker(
    this.text, {
    super.key,
    this.color,
    this.delay = const Duration(milliseconds: 300),
    this.size = 28,
  });
  final String text;
  final Color? color;
  final Duration delay;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bg = color ?? p.accent;
    return Semantics(
      liveRegion: true,
      label: text,
      excludeSemantics: true,
      child: PopIn(
        delay: delay,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(6),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .18),
                blurRadius: 6,
                offset: const Offset(2, 3),
              ),
            ],
          ),
          child: Text(
            text.toUpperCase(),
            style: context.type
                .sticker(size)
                .copyWith(color: bg == p.accent ? p.onAccent : p.surface),
          ),
        ),
      ),
    );
  }
}
