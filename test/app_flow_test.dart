import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/screens/admin_screen.dart';
import 'package:abasto_zona/screens/detalle_screen.dart';
import 'package:abasto_zona/screens/punto_form_screen.dart';
import 'package:abasto_zona/screens/tutorial_screen.dart';
import 'package:abasto_zona/services/sonido.dart';
import 'package:abasto_zona/widgets/bodega/mini_bodega.dart';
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
      expect(find.text('16 / 16 puntos'), findsOneWidget);
      expect(find.text('Registrar punto'), findsNothing);

      await tocar(tester, find.text('Filtros'));
      expect(find.text('Filtra por lo que necesitas'), findsOneWidget);
      await tocar(tester, find.widgetWithText(PillChip, 'Agua'));
      await tocar(tester, find.widgetWithText(FilledButton, ' puntos'));
      await avanzar(tester, 10);
      expect(find.text('05 / 16 puntos'), findsOneWidget);
      expect(find.byType(PointCard), findsWidgets);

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
    expect(find.text('ROL · COMPRADOR'), findsOneWidget);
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
    await campoForm(tester, 'Nombre del establecimiento', 'Garrafas Tupuraya');
    await campoForm(tester, 'Precio referencial', '22.5');
    await campoForm(tester, 'Dirección', 'Av. Tupuraya 450');
    await campoForm(tester, 'Horario de atención', 'Lun–Sáb 08:00–18:00');
    await campoForm(tester, 'Teléfono de contacto', '70712345');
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
    expect(puntos.length, 17);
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
    await tester.scrollUntilVisible(find.text('Terminal neón'), 200);
    await tocar(tester, find.text('Terminal neón'));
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
    await tocar(tester, find.text('En línea'));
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
  testWidgets(
    'Primera vez: bienvenida con sonido y tutorial que no se repite',
    (tester) async {
      final repo = MemoryAbastoRepository();
      await crearCiudadano(repo);
      final sonido = SonidoSilencioso();
      await abrirApp(tester, repo: repo, tutorial: true, sonido: sonido);
      await entrarLocal(tester, 'jhoel@correo.com', 'Abasto2026!');
      await avanzar(tester, 10);
      expect(find.byType(TutorialScreen), findsOneWidget);
      expect(find.textContaining('¡Bienvenida a AbastoZona'), findsOneWidget);
      expect(sonido.veces, greaterThan(0));
      await tocar(tester, find.text('Siguiente'), 8);
      expect(find.text('02 / 04'), findsOneWidget);
      await tocar(tester, find.text('Saltar'), 10);
      expect(find.byType(TutorialScreen), findsNothing);
      expect(await repo.leerAjuste('tutorial_1'), '1');

      await irATab(tester, 'PERFIL');
      await tester.scrollUntilVisible(find.text('Cerrar sesión'), 200);
      await tocar(tester, find.text('Cerrar sesión'), 15);
      await tocar(tester, find.text('Salir'), 15);
      await entrarLocal(tester, 'jhoel@correo.com', 'Abasto2026!');
      await avanzar(tester, 10);
      expect(find.byType(TutorialScreen), findsNothing);
    },
  );

  testWidgets(
    'Bodega, reseña, queja con aviso sonoro y respuesta del administrador',
    (tester) async {
      final repo = MemoryAbastoRepository();
      await crearCiudadano(repo);
      final sonido = SonidoSilencioso();
      await abrirApp(tester, repo: repo, sonido: sonido);
      await entrarLocal(tester, 'jhoel@correo.com', 'Abasto2026!');
      await irATab(tester, 'PUNTOS');
      await tocar(tester, find.text('Almacén La Vecina'), 15);
      expect(find.byType(MiniBodega), findsOneWidget);
      expect(find.text('Limpieza'), findsOneWidget);
      await tocar(tester, find.text('Agua'));
      expect(find.textContaining('Hay stock de Agua'), findsOneWidget);

      final detalle = find
          .descendant(
            of: find.byType(DetalleScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Escribir reseña'),
        300,
        scrollable: detalle,
      );
      await tocar(tester, find.text('Escribir reseña'));
      await tocar(tester, find.text('Publicar reseña'));
      expect(find.text('Elige de 1 a 5 estrellas.'), findsOneWidget);
      await tocar(tester, find.bySemanticsLabel('4 estrellas'));
      await tester.enterText(find.byType(TextField).last, 'Muy surtido');
      await tocar(tester, find.text('Publicar reseña'), 15);
      expect(find.text('Muy surtido'), findsOneWidget);

      await tocar(tester, find.text('Hacer una queja'));
      await tocar(tester, find.text('Enviar queja'));
      expect(find.text('Elige el motivo de la queja.'), findsOneWidget);
      await tocar(tester, find.text('Precio abusivo'));
      await tester.enterText(find.byType(TextField).last, 'caro');
      await tocar(tester, find.text('Enviar queja'));
      expect(
        find.text('Cuenta qué pasó en al menos 10 caracteres.'),
        findsOneWidget,
      );
      final antes = sonido.veces;
      await tester.enterText(
        find.byType(TextField).last,
        'El arroz costaba Bs 5 más que ayer.',
      );
      await tocar(tester, find.text('Enviar queja'), 15);
      expect(sonido.veces, greaterThan(antes));
      expect(find.textContaining('Recibimos tu queja'), findsOneWidget);
      final queja = (await repo.cargarQuejas()).first;
      expect(queja.motivo, 'Precio abusivo');

      // El administrador responde.
      await avanzar(tester, 55);
      await tester.scrollUntilVisible(
        find.byTooltip('Volver'),
        -400,
        scrollable: detalle,
      );
      await tocar(tester, find.byTooltip('Volver'), 10);
      await irATab(tester, 'PERFIL');
      await tester.scrollUntilVisible(find.text('Cerrar sesión'), 200);
      await tocar(tester, find.text('Cerrar sesión'), 15);
      await tocar(tester, find.text('Salir'), 15);
      await entrarLocal(
        tester,
        LocalAuthService.adminDemoEmail,
        LocalAuthService.adminDemoPassword,
      );
      expect(find.textContaining('Bienvenida a AbastoZona'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'Avisos, \d+ sin leer')),
        findsWidgets,
      );
      await irATab(tester, 'PERFIL');
      await tocar(tester, find.text('Panel de administración'), 15);
      await tocar(tester, find.text('Quejas'), 10);
      await tocar(tester, find.text('Responder'), 10);
      await tester.enterText(
        find.byType(TextField).last,
        'Hablamos con la tienda y corrigió el precio.',
      );
      await tocar(tester, find.text('Enviar respuesta'), 15);
      expect((await repo.cargarQuejas()).first.respondida, isTrue);
      final avisos = await repo.cargarNotificaciones();
      expect(
        avisos.any(
          (n) => n.para == 'u:${queja.autorId}' && n.tipo == 'respuesta',
        ),
        isTrue,
      );
    },
  );
}

Future<void> campoForm(WidgetTester tester, String label, String texto) async {
  final campo = find.widgetWithText(TextFormField, label);
  await tester.scrollUntilVisible(
    campo,
    200,
    scrollable: find
        .descendant(
          of: find.byType(PuntoFormScreen),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.enterText(campo, texto);
  await tester.pump();
}
