import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Glow que respira (blur 8 ↔ 18, opacidad .25 ↔ .5) cada 1.6 s.
class PulseGlow extends StatefulWidget {
  const PulseGlow({
    super.key,
    required this.child,
    required this.color,
    this.radius = 999,
    this.enabled = true,
  });
  final Widget child;
  final Color color;
  final double radius;
  final bool enabled;
  @override
  State<PulseGlow> createState() => _PulseGlowState();
}

class _PulseGlowState extends State<PulseGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(PulseGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.enabled && !reducirMovimiento(context)) {
      if (!_c.isAnimating) _c.repeat(reverse: true);
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: .25 + .25 * t),
                blurRadius: 8 + 10 * t,
              ),
            ],
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Bloque gris con brillo que barre de izquierda a derecha en 1.2 s.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, this.height = 16, this.width, this.radius = 8});
  final double height;
  final double? width;
  final double radius;
  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!reducirMovimiento(context) && !_c.isAnimating) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          gradient: LinearGradient(
            begin: Alignment(-1 + _c.value * 3 - 1, 0),
            end: Alignment(_c.value * 3 - 1, 0),
            colors: [
              p.surfaceMuted,
              Color.lerp(p.surfaceMuted, p.surface, .7)!,
              p.surfaceMuted,
            ],
          ),
        ),
      ),
    );
  }
}

/// Tres puntos que rebotan (botón ocupado).
class BouncingDots extends StatefulWidget {
  const BouncingDots({super.key, required this.color});
  final Color color;
  @override
  State<BouncingDots> createState() => _BouncingDotsState();
}

class _BouncingDotsState extends State<BouncingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Cargando',
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Transform.translate(
              offset: Offset(
                0,
                -6 * max(0, sin((_c.value - i * .15) * 2 * pi)).toDouble(),
              ),
              child: Container(
                width: 7,
                height: 7,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Controlador para sacudir un campo con error (±8 px, 3 oscilaciones, 350 ms).
class ShakeController extends ChangeNotifier {
  void shake() => notifyListeners();
}

class Shake extends StatefulWidget {
  const Shake({super.key, required this.controller, required this.child});
  final ShakeController controller;
  final Widget child;
  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );

  void _run() {
    if (!reducirMovimiento(context)) _c.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_run);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_run);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => Transform.translate(
      offset: Offset(8 * sin(_c.value * 3 * 2 * pi) * (1 - _c.value), 0),
      child: child,
    ),
    child: widget.child,
  );
}

/// Pop: escala 0 → 1.15 → 1 y rotación 0° → [angle] en 450 ms tras [delay].
class PopIn extends StatefulWidget {
  const PopIn({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 300),
    this.angle = -6,
    this.trigger,
    this.initial = true,
  });
  final Widget child;
  final Duration delay;
  final double angle;

  /// false: no anima al aparecer, solo cuando cambia [trigger].
  final bool initial;

  /// Si cambia, vuelve a hacer el pop (p. ej. al marcar favorito).
  final Object? trigger;
  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  Timer? _t;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.initial) {
      _play(widget.delay);
    } else {
      _c.value = 1;
    }
  }

  void _play(Duration delay) {
    if (reducirMovimiento(context)) {
      _c.value = 1;
      return;
    }
    _t?.cancel();
    _t = Timer(delay, () {
      if (mounted) _c.forward(from: 0);
    });
  }

  @override
  void didUpdateWidget(PopIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger) _play(Duration.zero);
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  static double _escala(double t) {
    if (t < .6) return Curves.easeOut.transform(t / .6) * 1.15;
    return 1.15 - .15 * Curves.elasticOut.transform((t - .6) / .4);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => Transform.rotate(
      angle: widget.angle * pi / 180 * Curves.easeOut.transform(_c.value),
      child: Transform.scale(scale: _escala(_c.value), child: child),
    ),
    child: widget.child,
  );
}

/// Lupa que gira en una trayectoria circular mientras se busca o carga.
class SearchingLens extends StatefulWidget {
  const SearchingLens({super.key, this.size = 40});
  final double size;
  @override
  State<SearchingLens> createState() => _SearchingLensState();
}

class _SearchingLensState extends State<SearchingLens>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!reducirMovimiento(context) && !_c.isAnimating) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Buscando',
    child: SizedBox(
      width: widget.size * 2,
      height: widget.size * 2,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final a = _c.value * 2 * pi;
          return Transform.translate(
            offset: Offset(cos(a), sin(a)) * widget.size * .35,
            child: child,
          );
        },
        child: Icon(
          Icons.search_rounded,
          size: widget.size,
          color: context.palette.accent,
        ),
      ),
    ),
  );
}

/// Elemento descartado (agotado): baja a 35 % y se tacha en 300 ms.
class Discarded extends StatelessWidget {
  const Discarded({super.key, required this.discarded, required this.child});
  final bool discarded;
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: discarded ? 1 : 0),
    duration: motion(context, AppMotion.normal),
    builder: (context, t, child) => Opacity(
      opacity: 1 - .65 * t,
      child: CustomPaint(
        foregroundPainter: _Tachado(t, context.palette.textSecondary),
        child: child,
      ),
    ),
    child: child,
  );
}

class _Tachado extends CustomPainter {
  _Tachado(this.t, this.color);
  final double t;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0) return;
    final y = size.height / 2;
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width * t, y),
      Paint()
        ..color = color
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(_Tachado old) => old.t != t || old.color != color;
}

/// Botón que al presionar escala a .97 en 100 ms y vuelve con easeOutBack.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;
  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => widget.enabled ? setState(() => _down = true) : null,
    onPointerUp: (_) => setState(() => _down = false),
    onPointerCancel: (_) => setState(() => _down = false),
    child: AnimatedScale(
      scale: _down ? .97 : 1,
      duration: motion(
        context,
        _down
            ? const Duration(milliseconds: 100)
            : const Duration(milliseconds: 200),
      ),
      curve: _down ? Curves.easeOut : AppMotion.back,
      child: widget.child,
    ),
  );
}
