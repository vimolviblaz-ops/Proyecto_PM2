import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_motion.dart';

/// Las letras aparecen como caracteres aleatorios y se van fijando de
/// izquierda a derecha hasta formar el texto final. Vuelve a animarse cada vez
/// que cambia [text] (por ejemplo, el contador al cambiar filtros).
class ScrambleText extends StatefulWidget {
  const ScrambleText(
    this.text, {
    super.key,
    this.style,
    this.duration = const Duration(milliseconds: 800),
    this.maxLines,
    this.textAlign,
  });
  final String text;
  final TextStyle? style;
  final Duration duration;
  final int? maxLines;
  final TextAlign? textAlign;

  @override
  State<ScrambleText> createState() => _ScrambleTextState();
}

class _ScrambleTextState extends State<ScrambleText> {
  static const _chars = 'ABCDEFGHIJKLMNÑOPQRSTUVWXYZ0123456789#%&';
  final _random = Random();
  Timer? _timer;
  late String _shown = widget.text;
  int _ticks = 0;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _start();
    }
  }

  @override
  void didUpdateWidget(ScrambleText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _start();
  }

  void _start() {
    _timer?.cancel();
    if (reducirMovimiento(context)) {
      setState(() => _shown = widget.text);
      return;
    }
    _ticks = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 40), (_) => _tick());
    _tick();
  }

  void _tick() {
    final target = widget.text;
    final t = _ticks++ * 40 / widget.duration.inMilliseconds;
    if (t >= 1) {
      _timer?.cancel();
      _timer = null;
      if (mounted) setState(() => _shown = target);
      return;
    }
    final buffer = StringBuffer();
    for (var i = 0; i < target.length; i++) {
      final c = target[i];
      final fijo = i / max(1, target.length) < t;
      buffer.write(
        fijo || c.trim().isEmpty ? c : _chars[_random.nextInt(_chars.length)],
      );
    }
    if (mounted) setState(() => _shown = buffer.toString());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.text,
    excludeSemantics: true,
    child: Text(
      _shown,
      style: widget.style,
      maxLines: widget.maxLines,
      overflow: widget.maxLines == null ? null : TextOverflow.ellipsis,
      textAlign: widget.textAlign,
    ),
  );
}
