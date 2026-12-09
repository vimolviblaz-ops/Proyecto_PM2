import 'dart:convert';

import 'package:abasto_zona/database/http_abasto_repository.dart';
import 'package:abasto_zona/main.dart';
import 'package:abasto_zona/widgets/punto_card.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

class _Api {
  Map<String, dynamic>? punto;
  final favoritas = <String>{};
  final reportes = <Map<String, dynamic>>[];
  int writes = 0;
  late final client = MockClient((request) async {
    final path = request.url.path;
    final body = request.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;
    dynamic data;
    if (path == '/api/auth/register') {
      data = {
        'token': 'a' * 64,
        'usuario': {'id': 7, 'nombre': body['nombre'], 'email': body['email']},
      };
    } else {
      if (request.method != 'GET') {
        expect(request.headers['Authorization'], 'Bearer ${'a' * 64}');
        writes++;
      }
      if (path == '/api/points' && request.method == 'GET') {
        data = punto == null ? [] : [punto];
      } else if (path == '/api/points' && request.method == 'POST') {
        punto = {
          ...body,
          'id': 1,
          'propietarioId': 7,
          'ultimaActualizacion': '2026-12-04T10:30:00.000',
        };
        data = punto;
      } else if (path == '/api/points/1' && request.method == 'PUT') {
        punto = {
          ...punto!,
          ...body,
          'estado': punto!['estado'],
          'propietarioId': 7,
        };
        data = punto;
      } else if (path == '/api/points/1' && request.method == 'DELETE') {
        punto = null;
        data = {'ok': true};
      } else if (path == '/api/points/1/reports') {
        punto!['estado'] = body['estado'];
        reportes.add({
          'puntoId': 1,
          'nombre': punto!['nombre'],
          'zona': punto!['zona'],
          'estado': body['estado'],
          'fecha': '2026-12-04T10:30:00.000',
        });
        data = punto;
      } else if (path == '/api/favorites') {
        if (request.method == 'PUT') favoritas.add(body['zona'] as String);
        if (request.method == 'DELETE') favoritas.remove(body['zona']);
        data = request.method == 'GET' ? favoritas.toList() : {'ok': true};
      } else if (path == '/api/reports') {
        data = reportes;
      } else {
        throw StateError('Ruta inesperada: ${request.method} $path');
      }
    }
    return http.Response(
      jsonEncode({'data': data}),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}

Finder field(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(TextFormField));

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/fonts/manrope.ttf'))).load();
    await (FontLoader('Roboto')
          ..addFont(rootBundle.load('assets/fonts/roboto-regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/roboto-bold.ttf')))
        .load();
  });
  testWidgets(
    'Cuenta, registro, edición, reporte, favorita y retirada desde la interfaz conectada',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = _Api();
      final repository = HttpAbastoRepository(
        'http://test',
        client: api.client,
      );
      addTearDown(repository.close);
      await tester.pumpWidget(
        MyApp(repository: repository, startOnLanding: false),
      );
      await tester.pumpAndSettle();
      expect(find.text('Demo'), findsNothing);
      await tester.tap(find.text('Registrar el primer punto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crear una cuenta'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Nombre'), 'Vecino de prueba');
      await tester.enterText(
        field('Correo electrónico'),
        'vecino@example.test',
      );
      await tester.enterText(field('Contraseña'), 'PruebaSegura2026!');
      await tester.tap(find.text('CREAR CUENTA'));
      await tester.pumpAndSettle();
      expect(find.text('Registrar un punto'), findsOneWidget);
      await tester.tap(find.text('Guardar punto'));
      await tester.pumpAndSettle();
      expect(
        api.writes,
        0,
        reason: 'La validación impide guardar un formulario vacío',
      );
      await tester.enterText(
        field('Nombre del establecimiento'),
        'Punto del barrio',
      );
      await tester.enterText(field('Precio referencial'), '22,50');
      await tester.enterText(field('Dirección'), 'Dirección de prueba 123');
      await tester.enterText(field('Horario de atención'), '08:00–18:00');
      await tester.enterText(field('Teléfono de contacto'), '70000000');
      await tester.tap(find.text('Guardar punto'));
      await tester.pumpAndSettle();
      expect(api.punto!['precio'], 22.5);
      expect(find.text('1 punto'), findsOneWidget);
      await tester.ensureVisible(find.byType(PuntoCard).first);
      await tester.tap(find.byType(PuntoCard).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Editar punto'));
      await tester.pumpAndSettle();
      await tester.enterText(
        field('Nombre del establecimiento'),
        'Punto editado',
      );
      await tester.tap(find.text('Guardar punto'));
      await tester.pumpAndSettle();
      expect(find.text('Punto editado'), findsWidgets);
      await tester.ensureVisible(find.byType(PuntoCard).first);
      await tester.tap(find.byType(PuntoCard).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Guardar zona favorita'));
      await tester.pumpAndSettle();
      expect(api.favoritas, {'Cala Cala'});
      await tester.ensureVisible(find.text('REPORTAR DISPONIBILIDAD'));
      await tester.tap(find.text('REPORTAR DISPONIBILIDAD'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agotado').last);
      await tester.tap(find.text('Guardar reporte'));
      await tester.pumpAndSettle();
      expect(api.reportes.single['estado'], 'Agotado');
      await tester.ensureVisible(find.text('Retirar punto del catálogo'));
      await tester.tap(find.text('Retirar punto del catálogo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(api.punto, isNotNull);
      await tester.tap(find.text('Retirar punto del catálogo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retirar punto'));
      await tester.pumpAndSettle();
      expect(api.punto, isNull);
      await tester.tap(find.text('ACTIVIDAD'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Punto editado'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Este punto fue retirado. Su reporte se conserva en tu historial.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
