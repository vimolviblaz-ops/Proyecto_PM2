import 'package:material_ui/material_ui.dart';

import '../../theme/app_motion.dart';

/// Entrada en cascada: fade 0 → 1 y Y 16 → 0 en 400 ms, con [index] × 70 ms
/// de retraso. Es finita: no deja un ticker activo al terminar.
class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 16,
  });
  final Widget child;
  final int index;
  final double offset;
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: AppMotion.out,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reducirMovimiento(context)) {
      _c.value = 1;
    } else {
      Future.delayed(AppMotion.stagger * widget.index.clamp(0, 8), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    builder: (context, child) => Opacity(
      opacity: _a.value,
      child: Transform.translate(
        offset: Offset(0, widget.offset * (1 - _a.value)),
        child: child,
      ),
    ),
    child: widget.child,
  );
}

/// Transición entre pantallas: fade + desplazamiento X 0.06 → 0 (350 ms),
/// vuelta en 250 ms.
Route<T> appRoute<T>(BuildContext context, Widget page) => PageRouteBuilder<T>(
  transitionDuration: motion(context, AppMotion.route),
  reverseTransitionDuration: motion(context, AppMotion.routeBack),
  pageBuilder: (context, animation, secondaryAnimation) => page,
  transitionsBuilder: (context, animation, secondaryAnimation, child) {
    final curved = CurvedAnimation(parent: animation, curve: AppMotion.out);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(.06, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  },
);

/// Fundido simple (splash → login/inicio).
Route<T> fadeRoute<T>(BuildContext context, Widget page) => PageRouteBuilder<T>(
  transitionDuration: motion(context, AppMotion.slow),
  pageBuilder: (context, animation, secondaryAnimation) => page,
  transitionsBuilder: (context, animation, secondaryAnimation, child) =>
      FadeTransition(opacity: animation, child: child),
);
