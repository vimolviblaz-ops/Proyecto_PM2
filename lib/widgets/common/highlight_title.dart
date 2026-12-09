import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Título en el que solo [highlight] va en el color de acento.
class HighlightTitle extends StatelessWidget {
  const HighlightTitle(
    this.text, {
    super.key,
    this.highlight,
    this.style,
    this.accent,
    this.maxLines = 3,
    this.textAlign,
  });
  final String text;
  final String? highlight;
  final TextStyle? style;
  final Color? accent;
  final int maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final base = style ?? context.type.display();
    final color = accent ?? context.palette.accent;
    final h = highlight;
    final i = h == null ? -1 : text.indexOf(h);
    final spans = i < 0
        ? [TextSpan(text: text)]
        : [
            TextSpan(text: text.substring(0, i)),
            TextSpan(
              text: h,
              style: TextStyle(color: color),
            ),
            TextSpan(text: text.substring(i + h!.length)),
          ];
    return Text.rich(
      TextSpan(children: spans),
      style: base,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
    );
  }
}
