import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_motion.dart';

/// Cursor "_" que parpadea cada 530 ms.
class BlinkingCursor extends StatefulWidget {
  const BlinkingCursor({super.key, this.style, this.char = '_'});
  final TextStyle? style;
  final String char;
  @override
  State<BlinkingCursor> createState() => _BlinkingCursorState();
}

class _BlinkingCursorState extends State<BlinkingCursor> {
  Timer? _timer;
  bool _on = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    if (!reducirMovimiento(context)) {
      _timer = Timer.periodic(
        const Duration(milliseconds: 530),
        (_) => setState(() => _on = !_on),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Opacity(
      opacity: _on ? 1 : 0,
      child: Text(widget.char, style: widget.style),
    ),
  );
}

/// Texto que se escribe letra por letra (40 ms por letra) con cursor.
class TypewriterText extends StatefulWidget {
  const TypewriterText(
    this.text, {
    super.key,
    this.style,
    this.cursorStyle,
    this.delay = Duration.zero,
    this.perChar = const Duration(milliseconds: 40),
  });
  final String text;
  final TextStyle? style, cursorStyle;
  final Duration delay, perChar;
  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText> {
  int _n = 0;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timer != null || _n > 0) return;
    if (reducirMovimiento(context)) {
      _n = widget.text.length;
      return;
    }
    _timer = Timer(widget.delay, () {
      _timer = Timer.periodic(widget.perChar, (t) {
        if (_n >= widget.text.length) {
          t.cancel();
          return;
        }
        setState(() => _n++);
      });
    });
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
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(widget.text.substring(0, _n), style: widget.style),
        ),
        BlinkingCursor(style: widget.cursorStyle ?? widget.style),
      ],
    ),
  );
}
