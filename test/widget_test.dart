import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/main.dart';
import 'package:abasto_zona/widgets/punto_card.dart';
import 'package:abasto_zona/screens/inicio_screen.dart';
import 'package:abasto_zona/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/roboto-regular.ttf'));
    await font.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  Future<void> launch(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    AbastoRepository? repository,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MyApp(
        repository:
            repository ??
            MemoryAbastoRepository(demoDate: DateTime(2026, 12, 4, 10, 30)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Inicio móvil y búsqueda sin coincidencias recuperable', (
    tester,
  ) async {
    await launch(tester);
    expect(find.text('AbastoZona'), findsOneWidget);
    expect(find.text('8 puntos'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'no-existe');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sin puntos con estos filtros'));
    expect(find.text('Sin puntos con estos filtros'), findsOneWidget);
    await tester.ensureVisible(find.text('Limpiar filtros'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Limpiar filtros'));
    await tester.pumpAndSettle();
    expect(find.text('8 puntos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Combina insumo, zona y disponibilidad', (tester) async {
    await launch(tester, size: const Size(1000, 1000));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Gas GLP'));
    await tester.pumpAndSettle();
    expect(find.text('4 puntos'), findsOneWidget);
    await tester.tap(find.byTooltip('Filtrar por zona y estado'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Centro').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Agotado'));
    await tester.tap(find.text('Mostrar resultados'));
    await tester.pumpAndSettle();
    expect(find.text('1 punto'), findsOneWidget);
    expect(find.text('Punto GLP Central'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Detalle, reporte y zona favorita comparten cambios con catálogo',
    (tester) async {
      final repository = MemoryAbastoRepository();
      await launch(
        tester,
        repository: repository,
        size: const Size(1000, 1100),
      );
      await tester.tap(find.byType(PuntoCard).first);
      await tester.pumpAndSettle();
      expect(find.text('Detalle del punto'), findsOneWidget);
      await tester.tap(find.byTooltip('Guardar zona favorita'));
      await tester.pumpAndSettle();
      expect(await repository.cargarFavoritas(), contains('Cala Cala'));
      await tester.ensureVisible(find.text('Reportar disponibilidad'));
      await tester.tap(find.text('Reportar disponibilidad'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agotado').last);
      await tester.tap(find.text('Guardar reporte'));
      await tester.pumpAndSettle();
      expect((await repository.cargarPuntos()).first.estado, 'Agotado');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mis zonas'));
      await tester.pumpAndSettle();
      expect(find.text('Garrafa GLP • Agotado'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Vista estrecha con texto ampliado no desborda', (tester) async {
    await launch(tester, size: const Size(320, 740));
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: InicioScreen(repository: MemoryAbastoRepository()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('Captura de la interfaz móvil', (tester) async {
    await launch(tester);
    final boundary = find.byType(RepaintBoundary).first;
    await expectLater(boundary, matchesGoldenFile('previews/inicio.png'));
  });
}
