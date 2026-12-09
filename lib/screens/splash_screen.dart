import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/effects/blinking_cursor.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'home_shell.dart';
import 'login_screen.dart';

/// Splash: la tecla de la marca entra con desenfoque y escala, luego se
/// escribe "abasto zona" letra por letra. Navega a Inicio si hay sesión o a
/// Inicio de sesión.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.duracion});
  final Duration duracion;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  bool _listo = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duracion, () {
      _listo = true;
      _seguir();
    });
  }

  void _seguir() {
    if (!mounted || !_listo) return;
    final state = AppScope.read(context);
    if (!state.iniciado) return;
    _timer?.cancel();
    if (state.usuario != null) state.cargar();
    Navigator.of(context).pushReplacement(
      fadeRoute(
        context,
        state.usuario != null ? const HomeShell() : const LoginScreen(),
      ),
    );
    _listo = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppScope.of(context); // se reconstruye cuando termina iniciar()
    WidgetsBinding.instance.addPostFrameCallback((_) => _seguir());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Scaffold(
      body: AppBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: motion(context, AppMotion.slow),
                curve: AppMotion.out,
                builder: (context, v, child) => ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: 12 * (1 - v),
                    sigmaY: 12 * (1 - v),
                  ),
                  child: Transform.scale(
                    scale: .8 + .2 * v,
                    child: Opacity(opacity: v, child: child),
                  ),
                ),
                child: const BrandKey(size: 96),
              ),
              const SizedBox(height: 28),
              TypewriterText(
                'abasto zona',
                delay: const Duration(milliseconds: 550),
                style: t.mono(28, 700).copyWith(color: p.textPrimary),
                cursorStyle: t.mono(28, 700).copyWith(color: p.accent),
              ),
              const SizedBox(height: 10),
              Text(
                t.caps('Gas, agua e insumos por zona · Cochabamba'),
                style: t.label(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ícono de marca tipo "tecla 3D": cuadrado redondeado con borde blanco y
/// sombra sólida desplazada en color acento.
class BrandKey extends StatelessWidget {
  const BrandKey({super.key, this.size = 96});
  final double size;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: 'AbastoZona',
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: p.dark ? p.surface : p.textPrimary,
          borderRadius: BorderRadius.circular(size * .21),
          border: Border.all(color: p.dark ? p.border : Colors.white, width: 4),
          boxShadow: [BoxShadow(color: p.accent, offset: const Offset(4, 4))],
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'A',
              style: context.type
                  .hero(size * .5)
                  .copyWith(color: p.dark ? p.accent : Colors.white),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: size * .12),
              child: Container(
                width: size * .14,
                height: size * .14,
                decoration: BoxDecoration(
                  color: p.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
