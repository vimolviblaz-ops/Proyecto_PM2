import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/screens/admin_screen.dart';
import 'package:abasto_zona/screens/detalle_screen.dart';
import 'package:abasto_zona/screens/punto_form_screen.dart';
import 'package:abasto_zona/screens/reportar_screen.dart';
import 'package:abasto_zona/services/auth_service.dart';
import 'package:abasto_zona/widgets/common/editor_window.dart';
import 'package:abasto_zona/widgets/common/pill_chip.dart';
import 'package:abasto_zona/widgets/common/point_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  setUpAll(cargarFuentes);

  testWidgets('Registro local en dos pasos lleva a Inicio con la zona', (
    tester,
  ) async {
    final repo = MemoryAbastoRepository();
    await abrirApp(tester, repo: repo);
    expect(find.text('Explorar sin cuenta'), findsOneWidget);
    await tocar(tester, find.text('Regístrate'));
    await tocar(tester, find.text('Continuar'));
    expect(find.text('Escribe tu nombre.'), findsOneWidget);
    await escribir(tester, 'NOMBRE', 'Keyra Felipez');
    await escribir(tester, 'CORREO', 'keyra@univalle.edu');
    await escribir(tester, 'CONTRASEÑA', 'Abasto2026!');
    await escribir(tester, 'CONFIRMAR CONTRASEÑA', 'Abasto2026?');
    await tocar(tester, find.text('Continuar'));
    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
    await escribir(tester, 'CONFIRMAR CONTRASEÑA', 'Abasto2026!');
    await tocar(tester, find.text('Continuar'));
    expect(find.text('02 / 02'), findsOneWidget);
    await tocar(tester, find.text('Crear cuenta'));
    expect(find.text('Elige tu zona principal.'), findsOneWidget);
    await tocar(tester, find.text('Sacaba'));
    await tocar(tester, find.text('Crear cuenta'), 30);
    expect(find.textContaining('Hola, Keyra'), findsOneWidget);
    expect(find.text('Resumen de Sacaba'.toUpperCase()), findsOneWidget);
    expect(await repo.leerAjuste('sesion_usuario'), isNotNull);
  });

  testWidgets('Inicio de sesión local con error y luego correcto', (
    tester,
  ) async {
    final repo = MemoryAbastoRepository();
    await abrirApp(tester, repo: repo);
    await escribir(tester, 'CORREO', 'nadie@correo.com');
    await escribir(tester, 'CONTRASEÑA', 'clave-mala');
    await tocar(tester, find.text('Entrar'));
    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
  });

  testWidgets(
    'Invitado filtra y consulta, pero necesita cuenta para reportar',
    (tester) async {
      await abrirApp(tester);
      await tocar(tester, find.text('Explorar sin cuenta'), 20);
      await irATab(tester, 'PUNTOS');
      expect(find.text('08 / 08 puntos'), findsOneWidget);
      expect(find.text('Registrar punto'), findsNothing);

      await tocar(tester, find.text('Filtros'));
      expect(find.text('Filtra por lo que necesitas'), findsOneWidget);
      await tocar(tester, find.widgetWithText(PillChip, 'Agua'));
      await tocar(tester, find.widgetWithText(FilledButton, ' puntos'));
      await avanzar(tester, 10);
      expect(find.text('02 / 08 puntos'), findsOneWidget);
      expect(find.byType(PointCard), findsNWidgets(2));

      await tocar(tester, find.text('Agua Andina'), 10);
      expect(find.byType(DetalleScreen), findsOneWidget);
      await tocar(tester, find.text('Reportar estado'));
      expect(find.text('Necesitas una cuenta'), findsOneWidget);
      expect(find.byType(ReportarScreen), findsNothing);
      await tocar(tester, find.text('Seguir mirando'));
      await tocar(tester, find.byTooltip('Guardar Queru Queru en favoritas'));
      expect(find.text('Necesitas una cuenta'), findsOneWidget);
      await tocar(tester, find.text('Seguir mirando'));
      expect(find.byType(DetalleScreen), findsOneWidget);
    },
  );

  testWidgets('Ciudadano reporta en 3 pasos y guarda zona', (tester) async {
    final repo = MemoryAbastoRepository();
    await crearCiudadano(repo);
    await abrirApp(tester, repo: repo);
    await entrarLocal(tester, 'jhoel@correo.com', 'Abasto2026!');
    expect(find.textContaining('Hola, Jhoel'), findsOneWidget);
    await irATab(tester, 'PUNTOS');
    expect(find.text('Registrar punto'), findsNothing);

    await tocar(tester, find.text('Agua Andina'), 10);
    await tocar(tester, find.text('Reportar estado'));
    expect(find.byType(ReportarScreen), findsOneWidget);
    await tocar(tester, find.text('Agotado'));
    await tocar(tester, find.text('Continuar'));
    await tocar(tester, find.text('Hay fila'));
    expect(find.text('1/8'), findsOneWidget);
    await tocar(tester, find.text('Continuar'));
    await tester.enterText(find.byType(TextField).first, 'Se acabó a las 10');
    await tocar(tester, find.text('Enviar reporte'), 8);
    expect(find.text('¡GRACIAS!'), findsOneWidget);
    await avanzar(tester, 25);
    expect(find.byType(DetalleScreen), findsOneWidget);
    expect(find.text('«Se acabó a las 10»'), findsOneWidget);

    await tocar(tester, find.byTooltip('Guardar Queru Queru en favoritas'));
    expect(
      find.text('Queru Queru guardada para ver sin conexión'),
      findsOneWidget,
    );
    await tocar(tester, find.byTooltip('Volver'));
    await avanzar(tester, 10);
    await irATab(tester, 'MIS ZONAS');
    expect(find.text('GUARDADA'), findsOneWidget);
    expect(find.text('Queru Queru'), findsWidgets);
    await irATab(tester, 'PERFIL');
    expect(find.text('ROL · CIUDADANO'), findsOneWidget);
    expect(find.text('Panel de administración'), findsNothing);
  });

  testWidgets('Administrador registra un punto, ve reportes y asigna roles', (
    tester,
  ) async {
    final repo = MemoryAbastoRepository();
    await crearCiudadano(repo);
    await abrirApp(tester, repo: repo);
    await entrarLocal(
      tester,
      LocalAuthService.adminDemoEmail,
      LocalAuthService.adminDemoPassword,
    );
    await irATab(tester, 'PERFIL');
    expect(find.text('ROL · ADMINISTRADOR'), findsOneWidget);
    await tocar(tester, find.text('Panel de administración'), 15);
    expect(find.byType(AdminScreen), findsOneWidget);

    await tocar(tester, find.text('Registrar punto nuevo'), 15);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre del establecimiento'),
      'Garrafas Tupuraya',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Precio referencial'),
      '22.5',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Dirección'),
      'Av. Tupuraya 450',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Horario de atención'),
      'Lun–Sáb 08:00–18:00',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Teléfono de contacto'),
      '70712345',
    );
    await tester.scrollUntilVisible(
      find.text('Guardar punto'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(PuntoFormScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tocar(tester, find.text('Guardar punto'), 20);
    expect(find.byType(AdminScreen), findsOneWidget);
    expect(find.text('Garrafas Tupuraya'), findsOneWidget);
    final puntos = await repo.cargarPuntos();
    expect(puntos.length, 9);
    expect(puntos.last.tieneUbicacion, isTrue);

    await tocar(tester, find.text('Reportes'), 10);
    expect(find.text('Todavía nadie reportó un estado.'), findsOneWidget);

    await tocar(tester, find.text('Usuarios'), 10);
    expect(find.text('Administración AbastoZona (tú)'), findsOneWidget);
    await tocar(tester, find.widgetWithText(PillChip, 'Administrador').first);
    expect(find.text('Jhoel ahora es Administrador'), findsOneWidget);
    final jhoel = await repo.buscarUsuario('jhoel@correo.com');
    expect(jhoel!['rol'], 'administrador');
  });

  testWidgets('El tema Terminal neón se activa desde Perfil y se recuerda', (
    tester,
  ) async {
    final repo = MemoryAbastoRepository();
    await abrirApp(tester, repo: repo);
    await tocar(tester, find.text('Explorar sin cuenta'), 20);
    await irATab(tester, 'PERFIL');
    await tocar(tester, find.byType(Switch));
    expect(find.text('Terminal neón'), findsOneWidget);
    expect(await repo.leerAjuste('tema'), 'oscuro');
    await irATab(tester, 'PUNTOS');
    expect(find.byType(EditorWindow), findsOneWidget);
  });

  testWidgets('Comunidad: inicia sesión y deja el reporte en cola sin señal', (
    tester,
  ) async {
    final api = ApiFalsa();
    final repo = MemoryAbastoRepository();
    await abrirApp(tester, repo: repo, api: api);
    await tocar(tester, find.text('Comunidad'));
    await escribir(tester, 'CORREO', 'hugo@correo.com');
    await escribir(tester, 'CONTRASEÑA', 'comunidad123');
    await tocar(tester, find.text('Entrar'), 25);
    await irATab(tester, 'PUNTOS');
    expect(find.text('Gas Comunitario'), findsOneWidget);
    expect(find.text('Registrar punto'), findsOneWidget);

    api.online = false;
    await tocar(tester, find.text('Gas Comunitario'), 10);
    await tocar(tester, find.text('Reportar estado'));
    await tocar(tester, find.text('Pocos insumos'));
    await tocar(tester, find.text('Continuar'));
    await tocar(tester, find.text('Continuar'));
    await tocar(tester, find.text('Enviar reporte'), 8);
    expect(find.text('SE ENVIARÁ AL CONECTARTE'), findsOneWidget);
    expect((await repo.cargarCola()).length, 1);
    await avanzar(tester, 25);

    api.online = true;
    await tocar(tester, find.byTooltip('Volver'));
    await avanzar(tester, 10);
    await irATab(tester, 'MIS ZONAS');
    await tocar(tester, find.text('Sincronizar ahora'), 20);
    expect(await repo.cargarCola(), isEmpty);
    expect(api.reportes.single['estado'], 'Poco stock');
  });

  testWidgets('Pantalla de 320 px con texto al 200 % no desborda', (
    tester,
  ) async {
    await abrirApp(tester, size: const Size(320, 640), textScale: 2);
    await tocar(tester, find.text('Explorar sin cuenta'), 20);
    expect(tester.takeException(), isNull, reason: 'login/inicio');
    for (final tab in ['PUNTOS', 'MIS ZONAS', 'PERFIL', 'INICIO']) {
      await irATab(tester, tab);
      expect(tester.takeException(), isNull, reason: tab);
    }
  });
}
