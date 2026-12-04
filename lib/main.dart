import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'database/abasto_repository.dart';
import 'screens/inicio_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.repository});
  final AbastoRepository? repository;
  @override
  Widget build(BuildContext context) {
    final mobile =
        !kIsWeb &&
        {
          TargetPlatform.android,
          TargetPlatform.iOS,
          TargetPlatform.macOS,
        }.contains(defaultTargetPlatform);
    return MaterialApp(
      title: 'AbastoZona',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      home: InicioScreen(
        repository:
            repository ??
            (mobile ? SqliteAbastoRepository() : MemoryAbastoRepository()),
      ),
    );
  }
}
