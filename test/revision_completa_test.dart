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

  Future<void> entrar(WidgetTester tester, String email, String clave) async {
    final campos = find.byType(TextField);
    await tester.enterText(campos.at(0), email);
    await tester.enterText(campos.at(1), clave);
    await tocar(tester, find.text('Entrar').last, 25);
    await avanzar(tester, 20);
  }

  Future<void> salir(WidgetTester tester) async {
    await tab(tester, 'PERFIL');
    await tester.scrollUntilVisible(
      texto('Cerrar sesión'),
      300,
      scrollable: vertical,
    );
    await tocar(tester, texto('Cerrar sesión'), 20);
    await tocar(tester, find.text('Salir'), 20);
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
          await entrar(
            tester,
            LocalAuthService.adminDemoEmail,
            LocalAuthService.adminDemoPassword,
          );
          limpio(tester, 'inicio');

          await tocar(tester, find.byTooltip('Avisos').first, 10);
          limpio(tester, 'avisos');
          await tester.tapAt(Offset(size.width > 900 ? 300 : 10, 300));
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
          await tab(tester, 'PANEL');
          limpio(tester, 'panel admin');
          await tester.scrollUntilVisible(
            texto('Exportar catálogo (CSV)'),
            300,
            scrollable: vertical,
          );
          limpio(tester, 'panel admin abajo');
          await tocar(tester, texto('Verificar'), 15);
          limpio(tester, 'verificar tienda');

          await tab(tester, 'GESTIÓN');
          limpio(tester, 'gestión');
          for (final s in [
            'Reportes',
            'Quejas',
            'Reseñas',
            'Usuarios',
            'Puntos',
          ]) {
            await tocar(tester, find.text(s).last, 10);
            limpio(tester, 'admin $s');
          }
          await tocar(tester, find.text('Registrar punto nuevo'), 15);
          limpio(tester, 'formulario punto');
          await volver(tester);

          await tab(tester, 'PERFIL');
          limpio(tester, 'perfil');
          await tocar(tester, texto('Panel de administración'), 15);
          expect(find.byType(AdminScreen), findsOneWidget);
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
          limpio(tester, 'fin admin');

          // Negocio: su tienda, su stock y sus clientes.
          await salir(tester);
          await entrar(
            tester,
            LocalAuthService.negocioDemoEmail,
            LocalAuthService.negocioDemoPassword,
          );
          limpio(tester, 'mi tienda');
          expect(texto('Mi tienda'), findsWidgets);
          await tester.scrollUntilVisible(
            texto('Horario y contacto'),
            200,
            scrollable: vertical,
          );
          await tester.drag(vertical, const Offset(0, -150));
          // Deja que se cierre el aviso de bienvenida (5 s).
          await avanzar(tester, 60);
          await tocar(tester, texto('No vendo').last, 6);
          expect(texto('Guardar stock'), findsOneWidget);
          await tester.scrollUntilVisible(
            texto('Guardar stock'),
            300,
            scrollable: vertical,
          );
          await tocar(tester, texto('Guardar stock'), 15);
          limpio(tester, 'guardar stock');
          await tab(tester, 'CLIENTES');
          limpio(tester, 'clientes reseñas');
          await tocar(tester, texto('Responder'), 12);
          limpio(tester, 'responder reseña');
          await tester.enterText(
            find.byType(TextField).last,
            'Gracias por su visita, vecina.',
          );
          await tocar(tester, texto('Enviar respuesta'), 15);
          limpio(tester, 'reseña respondida');
          await tocar(tester, find.text('Quejas').last, 10);
          limpio(tester, 'clientes quejas');
          await tab(tester, 'PERFIL');
          limpio(tester, 'perfil negocio');

          // Comprador: inicio, zonas y perfil de siempre.
          await salir(tester);
          await entrar(
            tester,
            LocalAuthService.compradorDemoEmail,
            LocalAuthService.compradorDemoPassword,
          );
          limpio(tester, 'inicio comprador');
          await tab(tester, 'MIS ZONAS');
          limpio(tester, 'zonas');
          await tab(tester, 'PERFIL');
          limpio(tester, 'perfil comprador');
          expect(find.byType(PointCard), findsNothing);
        },
      );
    }
  }
}
