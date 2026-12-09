import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_motion.dart';

/// Texto gigante cuyo relleno es una fotografía que se desplaza lentamente
/// (8 s ida y vuelta), como si hubiera un video dentro de las letras. Mientras
/// la imagen carga, o si falla, usa un degradado animado con [colors].
///
/// [child] es el texto (en blanco) que sirve de máscara; así se puede combinar
/// con [WeightShiftText].
class MaskedText extends StatefulWidget {
  const MaskedText({
    super.key,
    required this.child,
    required this.colors,
    this.image,
  });
  final Widget child;
  final List<Color> colors;
  final ImageProvider? image;

  @override
  State<MaskedText> createState() => _MaskedTextState();
}

class _MaskedTextState extends State<MaskedText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );
  ui.Image? _image;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reducirMovimiento(context)) {
      _c.stop();
      _c.value = .5;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
    _resolve();
  }

  void _resolve() {
    final provider = widget.image;
    if (provider == null) return;
    final stream = provider.resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    if (_listener != null) _stream?.removeListener(_listener!);
    _listener = ImageStreamListener((info, _) {
      if (mounted) setState(() => _image = info.image);
    }, onError: (_, _) {});
    _stream = stream..addListener(_listener!);
  }

  @override
  void dispose() {
    if (_listener != null) _stream?.removeListener(_listener!);
    _c.dispose();
    super.dispose();
  }

  Shader _shader(Rect rect) {
    final t = Curves.easeInOut.transform(_c.value);
    final img = _image;
    if (img == null) {
      return LinearGradient(
        colors: widget.colors,
        begin: Alignment(-1 - t, -1),
        end: Alignment(1 + (1 - t) * 2, 1),
        tileMode: TileMode.mirror,
      ).createShader(rect);
    }
    // Escala la foto para cubrir 1.5 veces el ancho y la desplaza.
    final scale = max(
      rect.width * 1.5 / img.width,
      rect.height * 1.6 / img.height,
    );
    final w = img.width * scale, h = img.height * scale;
    final dx = -(w - rect.width) * t;
    final dy = -(h - rect.height) * .45;
    final m = Matrix4.identity()
      ..translateByDouble(rect.left + dx, rect.top + dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
    return ImageShader(img, TileMode.clamp, TileMode.clamp, m.storage);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: _shader,
      child: child,
    ),
    child: widget.child,
  );
}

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
