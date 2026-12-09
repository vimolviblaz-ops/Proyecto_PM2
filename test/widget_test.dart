import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/main.dart';
import 'package:abasto_zona/widgets/punto_card.dart';
import 'package:abasto_zona/screens/inicio_screen.dart';
import 'package:abasto_zona/theme/app_theme.dart';
import 'package:abasto_zona/widgets/motion.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/fonts/manrope.ttf'))).load();
    final font = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/roboto-regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/roboto-bold.ttf'));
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
        startOnLanding: false,
        repository:
            repository ??
            MemoryAbastoRepository(demoDate: DateTime(2026, 12, 4, 10, 30)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openFirst(WidgetTester tester) async {
    final name = tester
        .widget<PuntoCard>(find.byType(PuntoCard).first)
        .punto
        .nombre;
    await tester.ensureVisible(find.text(name).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).first);
    await tester.pumpAndSettle();
    expect(find.text('Detalle del punto'), findsOneWidget);
  }

  testWidgets('Inicio móvil y búsqueda sin coincidencias recuperable', (
    tester,
  ) async {
    await launch(tester);
    expect(find.text('ABASTOZONA'), findsOneWidget);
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
    await tester.tap(find.text('GAS GLP'));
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
      await openFirst(tester);
      expect(find.text('Detalle del punto'), findsOneWidget);
      await tester.tap(find.byTooltip('Guardar zona favorita'));
      await tester.pumpAndSettle();
      expect(await repository.cargarFavoritas(), contains('Cala Cala'));
      await tester.scrollUntilVisible(
        find.text('REPORTAR DISPONIBILIDAD'),
        250,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('REPORTAR DISPONIBILIDAD'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agotado').last);
      await tester.tap(find.text('Guardar reporte'));
      await tester.pumpAndSettle();
      expect((await repository.cargarPuntos()).first.estado, 'Agotado');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('MIS ZONAS'));
      await tester.pumpAndSettle();
      expect(find.text('Garrafa GLP • Agotado'), findsOneWidget);
      await tester.tap(find.text('ACTIVIDAD'));
      await tester.pumpAndSettle();
      expect(find.text('1 reporte guardado'), findsOneWidget);
      expect(find.text('Distribuidora del Norte'), findsOneWidget);
      await tester.tap(find.text('Distribuidora del Norte'));
      await tester.pumpAndSettle();
      expect(find.text('Detalle del punto'), findsOneWidget);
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
  testWidgets('Error de carga permite reintentar sin perder la navegación', (
    tester,
  ) async {
    final repository = _FallaCarga();
    await launch(tester, repository: repository);
    expect(find.text('No pudimos cargar los puntos'), findsOneWidget);
    repository.fallar = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('8 puntos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Reporte fallido conserva estado y permite reintentar', (
    tester,
  ) async {
    final repository = _FallaReporte();
    await launch(tester, repository: repository, size: const Size(1000, 1100));
    await openFirst(tester);
    await tester.scrollUntilVisible(find.text('REPORTAR DISPONIBILIDAD'), 250);
    await tester.pumpAndSettle();
    await tester.tap(find.text('REPORTAR DISPONIBILIDAD'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agotado').last);
    await tester.tap(find.text('Guardar reporte'));
    await tester.pumpAndSettle();
    expect(
      find.text('No se pudo guardar el reporte. Intenta de nuevo.'),
      findsOneWidget,
    );
    expect((await repository.cargarPuntos()).first.estado, 'Disponible');
    expect(await repository.cargarReportes(), isEmpty);
    repository.fallar = false;
    await tester.tap(find.text('REPORTAR DISPONIBILIDAD'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agotado').last);
    await tester.tap(find.text('Guardar reporte'));
    await tester.pumpAndSettle();
    expect((await repository.cargarReportes()).single.estado, 'Agotado');
    expect(tester.takeException(), isNull);
  });
  testWidgets('Movimiento reducido y navegación en 320 px con texto al 200 %', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: const TextScaler.linear(2),
          ),
          child: child!,
        ),
        home: InicioScreen(repository: MemoryAbastoRepository()),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(InicioScreen));
    expect(motionDuration(context), Duration.zero);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('ACTIVIDAD'));
    await tester.pumpAndSettle();
    expect(find.text('Aún no tienes reportes'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('MIS ZONAS'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('EXPLORAR'));
    await tester.pumpAndSettle();
    await openFirst(tester);
    expect(find.text('Detalle del punto'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('REPORTAR DISPONIBILIDAD'), 250);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('Captura de la interfaz móvil', (tester) async {
    await launch(tester);
    final boundary = find.byType(RepaintBoundary).first;
    await expectLater(boundary, matchesGoldenFile('previews/inicio.png'));
  });
  testWidgets('Vista de escritorio y detalle adaptables', (tester) async {
    await launch(tester, size: const Size(1280, 1000));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await expectLater(
      find.byType(RepaintBoundary).first,
      matchesGoldenFile('previews/escritorio.png'),
    );
    await openFirst(tester);
    await expectLater(
      find.byType(RepaintBoundary).first,
      matchesGoldenFile('previews/detalle.png'),
    );
    expect(tester.takeException(), isNull);
  });
}

class _FallaCarga extends MemoryAbastoRepository {
  bool fallar = true;
  @override
  Future<Set<String>> cargarFavoritas() async {
    if (fallar) throw StateError('Sin almacenamiento');
    return super.cargarFavoritas();
  }
}

class _FallaReporte extends MemoryAbastoRepository {
  bool fallar = true;
  @override
  Future<void> reportar(int id, String estado, DateTime fecha) async {
    if (fallar) throw StateError('Sin almacenamiento');
    return super.reportar(id, estado, fecha);
  }
}
