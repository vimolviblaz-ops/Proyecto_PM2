import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_motion.dart';

/// Cinta de texto infinita (40 px/s) separada por " · ". [outline] dibuja solo
/// el contorno de las letras. [reverse] la mueve hacia la derecha. Al mantener
/// pulsado se detiene con desaceleración de 300 ms.
class MarqueeText extends StatefulWidget {
  const MarqueeText({
    super.key,
    required this.items,
    required this.style,
    this.outline = false,
    this.reverse = false,
    this.speed = 40,
  });
  final List<String> items;
  final TextStyle style;
  final bool outline, reverse;
  final double speed;
  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  Duration _last = Duration.zero;
  double _offset = 0, _factor = 1, _target = 1;

  String get _texto => '${widget.items.join(' · ')} · ';

  TextStyle get _estilo => widget.outline
      ? widget.style.copyWith(
          color: null,
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = widget.style.color ?? const Color(0xFF000000),
        )
      : widget.style;

  double _ancho = 1, _alto = 20;

  void _medir() {
    final tp = TextPainter(
      text: TextSpan(text: _texto, style: _estilo),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    _ancho = tp.width.clamp(1, double.infinity);
    _alto = tp.height;
    tp.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _medir();
    if (reducirMovimiento(context)) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(MarqueeText old) {
    super.didUpdateWidget(old);
    _medir();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    // Aproximación exponencial: llega al objetivo en ~300 ms.
    _factor += (_target - _factor) * (dt / .1).clamp(0.0, 1.0);
    setState(() => _offset = (_offset + widget.speed * dt * _factor) % _ancho);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = _estilo;
    return Semantics(
      label: widget.items.join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        onLongPressStart: (_) => _target = 0,
        onLongPressEnd: (_) => _target = 1,
        onTapDown: (_) => _target = 0,
        onTapUp: (_) => _target = 1,
        onTapCancel: () => _target = 1,
        child: ClipRect(
          child: LayoutBuilder(
            builder: (context, c) {
              final copias = (c.maxWidth / _ancho).ceil() + 2;
              final dx = widget.reverse ? _offset - _ancho : -_offset;
              return SizedBox(
                width: c.maxWidth,
                height: _alto,
                child: OverflowBox(
                  alignment: Alignment.centerLeft,
                  maxWidth: double.infinity,
                  child: Transform.translate(
                    offset: Offset(dx, 0),
                    child: Text(
                      List.filled(copias, _texto).join(),
                      style: style,
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
