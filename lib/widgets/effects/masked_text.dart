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
