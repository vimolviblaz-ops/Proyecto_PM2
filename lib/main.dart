import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';

import 'package:material_ui/material_ui.dart';

import 'database/abasto_repository.dart';
import 'database/http_abasto_repository.dart';
import 'database/local_repository.dart';
import 'screens/landing_screen.dart';
import 'screens/cuenta_screen.dart';
import 'screens/inicio_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/motion.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp(startOnLanding: !bool.fromEnvironment('ABASTO_ONLINE')));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.repository, this.startOnLanding = true});
  final AbastoRepository? repository;
  final bool startOnLanding;
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AbastoRepository _repository;
  late final HttpAbastoRepository _communityRepository;
  SemanticsHandle? _webSemantics;
  @override
  void initState() {
    super.initState();
    if (kIsWeb) _webSemantics = SemanticsBinding.instance.ensureSemantics();
    const apiUrl = String.fromEnvironment(
      'API_URL',
      defaultValue: 'http://localhost:8089',
    );
    _communityRepository = widget.repository is HttpAbastoRepository
        ? widget.repository as HttpAbastoRepository
        : HttpAbastoRepository(apiUrl);
    const online = bool.fromEnvironment('ABASTO_ONLINE');
    _repository =
        widget.repository ??
        (online && !widget.startOnLanding
            ? _communityRepository
            : crearRepositorioLocal());
  }

  @override
  void dispose() {
    _webSemantics?.dispose();
    if (widget.repository == null && _repository is HttpAbastoRepository) {
      _repository.close();
    }
    if (widget.repository == null && _repository is SqliteAbastoRepository) {
      unawaited(_repository.close());
    }
    if (_communityRepository != _repository) _communityRepository.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AbastoZona',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      builder: (context, child) =>
          HeroMode(enabled: !reducirMovimiento(context), child: child!),
      home: Builder(
        builder: (context) => widget.startOnLanding
            ? LandingScreen(
                onExplore: (tipo) => Navigator.push(
                  context,
                  animatedRoute<void>(
                    context,
                    InicioScreen(repository: _repository, initialType: tipo),
                  ),
                ),
                onFavorites: () => Navigator.push(
                  context,
                  animatedRoute<void>(
                    context,
                    InicioScreen(repository: _repository, initialTab: 1),
                  ),
                ),
                nombreCuenta: _communityRepository.cuenta?.nombre,
                onAccount: (registro) async {
                  final success = await Navigator.push(
                    context,
                    animatedRoute<bool>(
                      context,
                      CuentaScreen(
                        repository: _communityRepository,
                        registroInicial: registro,
                      ),
                    ),
                  );
                  if (success == true && mounted) setState(() {});
                },
                onCommunity: () async {
                  await Navigator.push(
                    context,
                    animatedRoute<void>(
                      context,
                      InicioScreen(repository: _communityRepository),
                    ),
                  );
                  if (mounted) setState(() {});
                },
              )
            : InicioScreen(repository: _repository),
      ),
    );
  }
}
