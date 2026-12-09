import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/main.dart';
import 'package:abasto_zona/screens/landing_screen.dart';
import 'package:abasto_zona/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/fonts/manrope.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  Future<void> launch(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MyApp(
        repository: MemoryAbastoRepository(
          demoDate: DateTime(2026, 12, 4, 10, 30),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final context = tester.element(find.byType(LandingScreen));
      for (final photo in ['market', 'groceries', 'gas', 'water']) {
        await precacheImage(AssetImage('assets/photos/$photo.jpg'), context);
      }
    });
    await tester.pumpAndSettle();
  }

  testWidgets(
    'La landing dirige a abastos con el filtro aplicado y permite regresar',
    (tester) async {
      await launch(tester, const Size(1440, 1000));
      expect(find.text('Lo esencial de tu barrio, a mano.'), findsOneWidget);
      await expectLater(
        find.byType(RepaintBoundary).first,
        matchesGoldenFile('previews/landing.png'),
      );
      await tester.tap(find.text('Abastos'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(RepaintBoundary).first,
        matchesGoldenFile('previews/abastos_landing.png'),
      );
      await tester.ensureVisible(find.byKey(const Key('landing-abastos')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('landing-abastos')));
      await tester.pumpAndSettle();
      expect(find.text('2 puntos'), findsOneWidget);
      expect(find.text('Los abastos de tu zona'), findsOneWidget);
      expect(find.text('Almacén La Vecina'), findsOneWidget);
      await tester.tap(find.byTooltip('Volver al inicio').first);
      await tester.pumpAndSettle();
      expect(find.byType(LandingScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Acceso y registro abren su formulario desde el encabezado', (
    tester,
  ) async {
    await launch(tester, const Size(390, 850));
    for (final registro in [false, true]) {
      await tester.tap(find.text(registro ? 'CREAR CUENTA' : 'INICIAR SESIÓN'));
      await tester.pumpAndSettle();
      expect(find.text('Correo electrónico'), findsOneWidget);
      expect(find.text('Nombre'), registro ? findsOneWidget : findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(LandingScreen), findsOneWidget);
    }
  });

  testWidgets('Landing móvil, zonas y texto ampliado se adaptan a 320 px', (
    tester,
  ) async {
    await launch(tester, const Size(320, 900));
    await expectLater(
      find.byType(RepaintBoundary).first,
      matchesGoldenFile('previews/landing_movil.png'),
    );
    await tester.tap(find.byTooltip('Abrir menú'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mis zonas'));
    await tester.pumpAndSettle();
    expect(find.text('Tu barrio, a mano.'), findsOneWidget);
    await tester.tap(find.byTooltip('Volver al inicio'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: LandingScreen(
          onExplore: (_) {},
          onFavorites: () {},
          onCommunity: () {},
          onAccount: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
