import 'package:material_ui/material_ui.dart';

import '../../theme/app_motion.dart';

/// Al tocar o arrastrar el dedo sobre la palabra, las letras más cercanas
/// engordan de peso 300 a 900 (eje `wght` de la fuente variable).
class WeightShiftText extends StatefulWidget {
  const WeightShiftText(
    this.text, {
    super.key,
    required this.style,
    this.minWeight = 300,
    this.maxWeight = 900,
    this.restWeight = 900,
  });
  final String text;
  final TextStyle style;
  final double minWeight, maxWeight, restWeight;
  @override
  State<WeightShiftText> createState() => _WeightShiftTextState();
}

class _WeightShiftTextState extends State<WeightShiftText> {
  double? _dx; // posición del dedo en coordenadas locales
  final _keys = <GlobalKey>[];

  double _peso(int i, BoxConstraints c) {
    final dx = _dx;
    if (dx == null) return widget.restWeight;
    final box = _keys[i].currentContext?.findRenderObject() as RenderBox?;
    final parent = context.findRenderObject() as RenderBox?;
    if (box == null || parent == null || !box.hasSize) return widget.restWeight;
    final centro = parent
        .globalToLocal(box.localToGlobal(box.size.center(Offset.zero)))
        .dx;
    final rango = (widget.style.fontSize ?? 48) * 1.6;
    final cerca = (1 - ((centro - dx).abs() / rango)).clamp(0.0, 1.0);
    return widget.minWeight + (widget.maxWeight - widget.minWeight) * cerca;
  }

  void _set(Offset? p) => setState(() => _dx = p?.dx);

  @override
  Widget build(BuildContext context) {
    while (_keys.length < widget.text.length) {
      _keys.add(GlobalKey());
    }
    final dur = motion(context, AppMotion.fast);
    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanDown: (d) => _set(d.localPosition),
        onPanUpdate: (d) => _set(d.localPosition),
        onPanEnd: (_) => _set(null),
        onPanCancel: () => _set(null),
        child: MouseRegion(
          onHover: (e) => _set(e.localPosition),
          onExit: (_) => _set(null),
          child: LayoutBuilder(
            builder: (context, c) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < widget.text.length; i++)
                  TweenAnimationBuilder<double>(
                    key: _keys[i],
                    tween: Tween(end: _peso(i, c)),
                    duration: dur,
                    builder: (context, w, _) => Text(
                      widget.text[i],
                      style: widget.style.copyWith(
                        fontWeight: FontWeight
                            .values[((w / 100).round() - 1).clamp(0, 8)],
                        fontVariations: [FontVariation('wght', w)],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
