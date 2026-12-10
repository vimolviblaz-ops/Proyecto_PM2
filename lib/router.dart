import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'models/punto_distribucion.dart';
import 'screens/detalle_screen.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/registro_screen.dart';
import 'screens/reportar_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/tutorial_screen.dart';
import 'state/app_state.dart';
import 'theme/app_motion.dart';

/// Rutas con nombre de la app (go_router).
///
/// | Ruta                     | Pantalla          | Acceso            |
/// |--------------------------|-------------------|-------------------|
/// | `/`                      | Splash            | libre             |
/// | `/login`                 | Ingreso           | libre             |
/// | `/registro`              | Registro          | libre             |
/// | `/inicio`                | Inicio (pestañas) | sesión o invitado |
/// | `/tutorial`              | Bienvenida        | sesión            |
/// | `/punto/:id`             | Detalle del punto | sesión o invitado |
/// | `/punto/:id/reportar`    | Reportar estado   | **solo con cuenta** |
abstract final class Rutas {
  static const splash = '/';
  static const login = '/login';
  static const registro = '/registro';
  static const inicio = '/inicio';
  static const tutorial = '/tutorial';
  static String punto(int? id) => '/punto/$id';
  static String reportar(int? id) => '/punto/$id/reportar';
}

/// Crea el enrutador. [state] es el ViewModel global: el `redirect`
/// protege las rutas que exigen una sesión iniciada.
GoRouter crearRouter(
  AppState state, {
  required GlobalKey<NavigatorState> navigatorKey,
  Duration splash = const Duration(milliseconds: 1800),
}) => GoRouter(
  navigatorKey: navigatorKey,
  initialLocation: Rutas.splash,
  redirect: (context, estado) => redirigir(state, estado.matchedLocation),
  routes: [
    GoRoute(
      path: Rutas.splash,
      pageBuilder: (c, s) => _fundido(c, s, SplashScreen(duracion: splash)),
    ),
    GoRoute(
      path: Rutas.login,
      pageBuilder: (c, s) => _fundido(c, s, const LoginScreen()),
    ),
    GoRoute(
      path: Rutas.registro,
      pageBuilder: (c, s) => _deslizar(
        c,
        s,
        RegistroScreen(comunidad: s.uri.queryParameters['comunidad'] == '1'),
      ),
    ),
    GoRoute(
      path: Rutas.inicio,
      pageBuilder: (c, s) => _deslizar(
        c,
        s,
        HomeShell(
          initialTab: int.tryParse(s.uri.queryParameters['tab'] ?? '') ?? 0,
        ),
      ),
    ),
    GoRoute(
      path: Rutas.tutorial,
      pageBuilder: (c, s) => _fundido(c, s, const TutorialScreen()),
    ),
    GoRoute(
      path: '/punto/:id',
      redirect: (c, s) => _buscarPunto(state, s) == null ? Rutas.inicio : null,
      pageBuilder: (c, s) =>
          _deslizar(c, s, DetalleScreen(punto: _buscarPunto(state, s)!)),
      routes: [
        GoRoute(
          path: 'reportar',
          pageBuilder: (c, s) =>
              _deslizar(c, s, ReportarScreen(punto: _buscarPunto(state, s)!)),
        ),
      ],
    ),
  ],
);

/// Reglas de acceso, separadas para probarlas sin interfaz.
///
/// - Sin sesión, solo se puede estar en el splash, el ingreso o el registro.
/// - Reportar el estado de un punto exige una cuenta (no invitado).
String? redirigir(AppState state, String ruta) {
  const libres = {Rutas.splash, Rutas.login, Rutas.registro};
  if (libres.contains(ruta)) return null;
  if (state.usuario == null) return Rutas.login;
  if (ruta.endsWith('/reportar') && state.esInvitado) return Rutas.login;
  return null;
}

PuntoDistribucion? _buscarPunto(AppState state, GoRouterState s) {
  if (s.extra case final PuntoDistribucion p) return p;
  final id = int.tryParse(s.pathParameters['id'] ?? '');
  return state.puntos.where((p) => p.id == id).firstOrNull;
}

/// Fade + desplazamiento X 0.06 → 0, igual que `appRoute`.
Page<void> _deslizar(BuildContext context, GoRouterState s, Widget hijo) =>
    CustomTransitionPage<void>(
      key: s.pageKey,
      child: hijo,
      transitionDuration: motion(context, AppMotion.route),
      reverseTransitionDuration: motion(context, AppMotion.routeBack),
      transitionsBuilder: (context, animation, secondary, child) {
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

/// Fundido simple (splash → ingreso o inicio).
Page<void> _fundido(BuildContext context, GoRouterState s, Widget hijo) =>
    CustomTransitionPage<void>(
      key: s.pageKey,
      child: hijo,
      transitionDuration: motion(context, AppMotion.slow),
      transitionsBuilder: (context, animation, secondary, child) =>
          FadeTransition(opacity: animation, child: child),
    );
