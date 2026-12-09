import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_motion.dart';

/// Cada letra entra por separado: sube 20 px, gira 8°, crece de 0.9 a 1 y
/// aparece, con 35 ms de diferencia entre letras.
///
/// [highlight] pinta en [accent] la parte del texto que coincide.
class SplitText extends StatefulWidget {
  const SplitText(
    this.text, {
    super.key,
    required this.style,
    this.highlight,
    this.accent,
    this.delay = Duration.zero,
  });
  final String text;
  final TextStyle style;
  final String? highlight;
  final Color? accent;
  final Duration delay;

  @override
  State<SplitText> createState() => _SplitTextState();
}

class _SplitTextState extends State<SplitText>
    with SingleTickerProviderStateMixin {
  static const _porLetra = 450, _stagger = 35;
  late final AnimationController _c;

  int get _total =>
      widget.delay.inMilliseconds +
      _porLetra +
      _stagger * max(0, widget.text.length - 1);

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _total),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reducirMovimiento(context)) {
      _c.value = 1;
    } else if (!_c.isAnimating && _c.value == 0) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.text;
    final h = widget.highlight;
    final start = h == null ? -1 : text.indexOf(h);
    // Se agrupa por palabras para que el salto de línea sea natural.
    final palabras = <(int, String)>[];
    var i = 0;
    for (final w in text.split(' ')) {
      palabras.add((i, w));
      i += w.length + 1;
    }
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => LayoutBuilder(
          builder: (context, c) => Wrap(
            children: [
              for (final (inicio, palabra) in palabras) ...[
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: c.maxWidth),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var k = 0; k < palabra.length; k++)
                          _letra(palabra[k], inicio + k, start, h),
                      ],
                    ),
                  ),
                ),
                _letra(' ', inicio + palabra.length, start, h),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _letra(String c, int index, int start, String? h) {
    final ms =
        _c.value * _total - widget.delay.inMilliseconds - index * _stagger;
    final v = Curves.easeOutBack.transform((ms / _porLetra).clamp(0, 1));
    final o = Curves.easeOut.transform((ms / _porLetra).clamp(0, 1));
    final destacada = start >= 0 && index >= start && index < start + h!.length;
    return Opacity(
      opacity: o,
      child: Transform.translate(
        offset: Offset(0, 20 * (1 - v)),
        child: Transform.rotate(
          angle: (8 * pi / 180) * (1 - v),
          child: Transform.scale(
            scale: .9 + .1 * v,
            child: Text(
              c,
              style: destacada
                  ? widget.style.copyWith(color: widget.accent)
                  : widget.style,
            ),
          ),
        ),
      ),
    );
  }
}
