import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/screens/admin_screen.dart';
import 'package:abasto_zona/screens/detalle_screen.dart';
import 'package:abasto_zona/services/auth_service.dart';
import 'package:abasto_zona/widgets/common/point_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// Recorre todas las pantallas como administrador en celular pequeño,
/// celular normal y escritorio, en tema claro y oscuro, y falla ante
/// cualquier excepción o desborde de diseño.
void main() {
  setUpAll(cargarFuentes);

  Future<void> tab(WidgetTester tester, String nombre) async {
    final f = find.byWidgetPredicate(
      (w) => w is Text && w.data?.toLowerCase() == nombre.toLowerCase(),
    );
    await tocar(tester, f.last);
  }

  final vertical = find
      .byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      )
      .first;

  Finder texto(String x) => find.byWidgetPredicate(
    (w) => w is Text && w.data?.toLowerCase() == x.toLowerCase(),
  );

  void limpio(WidgetTester tester, String donde) =>
      const bool.fromEnvironment('VER')
      ? null
      : expect(tester.takeException(), isNull, reason: donde);

  Future<void> volver(WidgetTester tester) async {
    final v = find.byTooltip('Volver');
    if (v.evaluate().isNotEmpty) {
      await tocar(tester, v.first, 10);
    } else {
      await tester.pageBack();
      await avanzar(tester, 10);
    }
  }

  for (final (nombre, size, escala) in [
    ('320 px texto 130 %', const Size(320, 640), 1.3),
    ('412 px', const Size(412, 880), 1.0),
    ('escritorio 1280 px', const Size(1280, 800), 1.0),
  ]) {
    for (final oscuro in [false, true]) {
      testWidgets(
        'Recorrido completo · $nombre · ${oscuro ? 'oscuro' : 'claro'}',
        (tester) async {
          final repo = MemoryAbastoRepository();
          if (oscuro) await repo.guardarAjuste('tema', 'oscuro');
          await abrirApp(tester, repo: repo, size: size, textScale: escala);
          limpio(tester, 'login');
          await tocar(tester, find.text('Regístrate'), 12);
          limpio(tester, 'registro');
          await volver(tester);
          final campos = find.byType(TextField);
          await tester.enterText(campos.at(0), LocalAuthService.adminDemoEmail);
          await tester.enterText(
            campos.at(1),
            LocalAuthService.adminDemoPassword,
          );
          await tocar(tester, find.text('Entrar').last, 25);
          await avanzar(tester, 20);
          limpio(tester, 'inicio');

          await tocar(tester, find.byTooltip('Avisos').first, 10);
          limpio(tester, 'avisos');
          await tester.tapAt(const Offset(10, 300));
          await avanzar(tester, 10);

          await tab(tester, 'PUNTOS');
          limpio(tester, 'puntos');
          for (final punto in ['Almacén La Vecina', 'Punto GLP Central']) {
            final f = find.byWidgetPredicate(
              (w) => w is Text && w.data?.toLowerCase() == punto.toLowerCase(),
            );
            await tester.scrollUntilVisible(f, 300, scrollable: vertical);
            await tocar(tester, f, 30);
            expect(find.byType(DetalleScreen), findsOneWidget);
            limpio(tester, 'detalle $punto');
            await tocar(tester, find.text('Reportar estado'), 12);
            limpio(tester, 'reportar $punto');
            await volver(tester);
            await volver(tester);
          }

          await tab(tester, 'MAPA');
          limpio(tester, 'mapa');
          await tab(tester, 'MIS ZONAS');
          limpio(tester, 'zonas');
          await tab(tester, 'PERFIL');
          limpio(tester, 'perfil');

          await tocar(tester, texto('Panel de administración'), 15);
          expect(find.byType(AdminScreen), findsOneWidget);
          for (final s in ['Reportes', 'Quejas', 'Usuarios', 'Puntos']) {
            await tocar(tester, find.text(s).last, 10);
            limpio(tester, 'admin $s');
          }
          await tocar(tester, find.text('Registrar punto nuevo'), 15);
          limpio(tester, 'formulario punto');
          await volver(tester);
          await volver(tester);

          await tester.scrollUntilVisible(
            texto('Ver tutorial'),
            200,
            scrollable: vertical,
          );
          await tocar(tester, texto('Ver tutorial'), 15);
          limpio(tester, 'tutorial');
          while (find.text('Siguiente').evaluate().isNotEmpty) {
            await tocar(tester, find.text('Siguiente'), 8);
            limpio(tester, 'tutorial paso');
          }
          await tocar(tester, find.text('Empezar'), 10);
          limpio(tester, 'fin');
          expect(find.byType(PointCard), findsNothing);
        },
      );
    }
  }
}
