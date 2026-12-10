import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'database/abasto_repository.dart';
import 'database/http_abasto_repository.dart';
import 'database/local_repository.dart';

import 'package:go_router/go_router.dart';

import 'router.dart';
import 'screens/avisos.dart';
import 'services/sonido.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

/// URL de la API Comunidad (SQLite o Cloud Firestore en el servidor).
const apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://localhost:8089',
);

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.repository,
    this.api,
    this.conexion,
    this.splash = const Duration(milliseconds: 1800),
    this.iteracionesPbkdf2 = 12000,
    this.sonido,
    this.tutorial = true,
  });

  /// Repositorio local (por defecto SQLite). Las pruebas usan memoria.
  final AbastoRepository? repository;
  final HttpAbastoRepository? api;
  final Stream<bool>? conexion;
  final Duration splash;
  final int iteracionesPbkdf2;

  /// Sonido de los avisos (las pruebas pasan uno silencioso).
  final Sonido? sonido;

  /// Muestra la bienvenida y el mini tutorial la primera vez.
  final bool tutorial;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppState _state;
  late final GoRouter _router;
  late final Sonido _sonido = widget.sonido ?? SonidoAudio();
  final _navigatorKey = GlobalKey<NavigatorState>();
  SemanticsHandle? _webSemantics;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) _webSemantics = SemanticsBinding.instance.ensureSemantics();
    _state = AppState(
      local: widget.repository ?? crearRepositorioLocal(),
      api: widget.api ?? HttpAbastoRepository(apiUrl),
      conexion: widget.conexion,
      iteracionesPbkdf2: widget.iteracionesPbkdf2,
      tutorialActivo: widget.tutorial,
    );
    _router = crearRouter(
      _state,
      navigatorKey: _navigatorKey,
      splash: widget.splash,
    );
    unawaited(_state.iniciar());
  }

  @override
  void dispose() {
    _webSemantics?.dispose();
    if (widget.api == null) _state.api.close();
    final local = _state.almacen;
    if (widget.repository == null && local is SqliteAbastoRepository) {
      unawaited(local.close());
    }
    _router.dispose();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    state: _state,
    child: ListenableBuilder(
      listenable: _state,
      builder: (context, _) => MaterialApp.router(
        title: 'AbastoZona',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Palette.crema),
        darkTheme: buildTheme(Palette.terminal),
        themeMode: _state.modoOscuro ? ThemeMode.dark : ThemeMode.light,
        themeAnimationDuration: AppMotion.theme,
        themeAnimationCurve: AppMotion.out,
        routerConfig: _router,
        builder: (context, child) => AvisosHost(
          navigatorKey: _navigatorKey,
          sonido: _sonido,
          child: HeroMode(enabled: !reducirMovimiento(context), child: child!),
        ),
      ),
    ),
  );
}

/// Da acceso al [AppState] desde cualquier pantalla.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
