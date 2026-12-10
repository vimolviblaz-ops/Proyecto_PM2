// Capturas del rediseño para las diapositivas y la revisión.
//
//   flutter test test_capturas --update-goldens
//
// Las imágenes quedan en test_capturas/capturas/. No corre con `flutter
// test` normal porque está fuera de la carpeta test/.

import 'dart:io';

import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/screens/cuenta_screens.dart';
import 'package:abasto_zona/services/auth_service.dart';
import 'package:abasto_zona/widgets/cuenta/firma_pad.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers.dart';

Future<void> _iconos() async {
  final flutter = Platform.environment['FLUTTER_ROOT'] ?? r'C:\src\flutter';
  final f = File(
    '$flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
  );
  if (!f.existsSync()) return;
  final loader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  await loader.load();
}

Future<void> _foto(WidgetTester tester, String nombre) async {
  await avanzar(tester, 20);
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('capturas/$nombre.png'),
  );
}

Future<void> _irA(WidgetTester tester, String tab) async {
  final f = find.byWidgetPredicate(
    (w) => w is Text && w.data?.toLowerCase() == tab.toLowerCase(),
  );
  await tocar(tester, f.last, 20);
}

Future<void> _bajar(WidgetTester tester, double dy) async {
  await tester.drag(find.byType(Scrollable).first, Offset(0, -dy));
  await avanzar(tester, 10);
}

void main() {
  setUpAll(() async {
    await cargarFuentes();
    await _iconos();
  });

  const celular = Size(412, 880);
  const web = Size(1440, 960);

  testWidgets('01 login celular', (tester) async {
    await abrirApp(tester, size: celular);
    await _foto(tester, '01_login_celular');
  });

  testWidgets('02 login web', (tester) async {
    await abrirApp(tester, size: web);
    await _foto(tester, '02_login_web');
  });

  testWidgets('03 mi cuenta tienda celular', (tester) async {
    await abrirApp(tester, size: celular);
    await entrarLocal(
      tester,
      LocalAuthService.negocioDemoEmail,
      LocalAuthService.negocioDemoPassword,
    );
    await _irA(tester, 'Perfil');
    await _foto(tester, '03_cuenta_tienda_1');
    await _bajar(tester, 760);
    await _foto(tester, '03_cuenta_tienda_2');
    await _bajar(tester, 760);
    await _foto(tester, '03_cuenta_tienda_3');
  });

  testWidgets('04 mi cuenta comprador celular', (tester) async {
    await abrirApp(tester, size: celular);
    await entrarLocal(
      tester,
      LocalAuthService.compradorDemoEmail,
      LocalAuthService.compradorDemoPassword,
    );
    await _irA(tester, 'Perfil');
    await _foto(tester, '04_cuenta_comprador_1');
    await _bajar(tester, 760);
    await _foto(tester, '04_cuenta_comprador_2');
    await _bajar(tester, 760);
    await _foto(tester, '04_cuenta_comprador_3');
  });

  testWidgets('05 mi cuenta web', (tester) async {
    await abrirApp(tester, size: const Size(1440, 1500));
    await entrarLocal(
      tester,
      LocalAuthService.negocioDemoEmail,
      LocalAuthService.negocioDemoPassword,
    );
    await _irA(tester, 'Perfil');
    await _foto(tester, '05_cuenta_web');
  });

  testWidgets('06 contrato: firma del administrador', (tester) async {
    await abrirApp(tester, size: const Size(412, 1900));
    await entrarLocal(
      tester,
      LocalAuthService.adminDemoEmail,
      LocalAuthService.adminDemoPassword,
    );
    await _irA(tester, 'Perfil');
    await tocar(tester, find.text('Firma pendiente'), 20);
    final lista = find
        .descendant(
          of: find.byType(ContratoScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byType(FirmaPad),
      300,
      scrollable: lista,
    );
    final pad = tester.getRect(find.byType(FirmaPad));
    final g = await tester.startGesture(pad.centerLeft + const Offset(30, 10));
    for (var i = 1; i <= 24; i++) {
      await g.moveBy(Offset(10, (i.isEven ? -1 : 1) * (8 + i % 5 * 3)));
      await tester.pump();
    }
    await g.up();
    await tocar(tester, find.byType(Checkbox), 5);
    await _foto(tester, '06_contrato_firmar');
    await tocar(tester, find.text('Firmar y aceptar'), 20);
    await tester.drag(lista, const Offset(0, 3000));
    await _foto(tester, '06_contrato_firmado');
  });

  testWidgets('07 contratos y alertas', (tester) async {
    await abrirApp(tester, size: const Size(412, 1300));
    await entrarLocal(
      tester,
      LocalAuthService.adminDemoEmail,
      LocalAuthService.adminDemoPassword,
    );
    await _irA(tester, 'Perfil');
    await tocar(tester, find.text('Contratos y alertas'), 30);
    expect(find.byType(ContratosAdminScreen), findsOneWidget);
    await _foto(tester, '07_contratos_alertas');
  });

  testWidgets('08 datos personales y contraseña', (tester) async {
    await abrirApp(tester, size: celular, repo: MemoryAbastoRepository());
    await entrarLocal(
      tester,
      LocalAuthService.negocioDemoEmail,
      LocalAuthService.negocioDemoPassword,
    );
    await _irA(tester, 'Perfil');
    await tocar(tester, find.text('Editar'), 20);
    await _foto(tester, '08_datos_personales');
  });
}
