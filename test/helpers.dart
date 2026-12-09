import 'dart:convert';

import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/database/http_abasto_repository.dart';
import 'package:abasto_zona/main.dart';
import 'package:abasto_zona/services/auth_service.dart';
import 'package:abasto_zona/services/sonido.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

/// Carga las fuentes reales para que los desbordes se detecten igual que en
/// un dispositivo.
Future<void> cargarFuentes() async {
  const fuentes = {
    'Lora': ['Lora.ttf', 'Lora-Italic.ttf'],
    'Unbounded': ['Unbounded.ttf'],
    'Inter': ['Inter.ttf'],
    'InterTight': ['InterTight.ttf'],
    'JetBrainsMono': ['JetBrainsMono.ttf'],
    'BebasNeue': ['BebasNeue-Regular.ttf'],
  };
  for (final e in fuentes.entries) {
    final loader = FontLoader(e.key);
    for (final f in e.value) {
      loader.addFont(rootBundle.load('assets/fonts/$f'));
    }
    await loader.load();
  }
}

/// API Comunidad simulada en memoria. [online] = false simula sin señal.
class ApiFalsa {
  bool online = true;
  final puntos = <Map<String, dynamic>>[
    {
      'id': 1,
      'propietarioId': 7,
      'nombre': 'Gas Comunitario',
      'zona': 'Centro',
      'tipoInsumo': 'Garrafa GLP',
      'estado': 'Disponible',
      'precio': 22.5,
      'horario': '08:00 – 18:00',
      'direccion': 'Calle Sucre 100',
      'telefono': '70000099',
      'ultimaActualizacion': DateTime.now().toIso8601String(),
    },
  ];
  final favoritas = <String>{};
  final reportes = <Map<String, dynamic>>[];

  late final client = MockClient((request) async {
    if (!online) throw http.ClientException('sin red');
    final path = request.url.path;
    final body = request.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;
    dynamic data;
    if (path == '/api/auth/login' || path == '/api/auth/register') {
      if (path == '/api/auth/login' && body['password'] != 'comunidad123') {
        return http.Response(
          jsonEncode({
            'error': {'message': 'Correo o contraseña incorrectos.'},
          }),
          401,
          headers: {'content-type': 'application/json'},
        );
      }
      data = {
        'token': 'a' * 64,
        'usuario': {
          'id': 7,
          'nombre': body['nombre'] ?? 'Hugo Nava',
          'email': body['email'],
        },
      };
    } else if (path == '/api/auth/logout') {
      data = {'ok': true};
    } else if (path == '/api/points') {
      data = puntos;
    } else if (path.startsWith('/api/points/') && path.endsWith('/reports')) {
      final p = puntos.first;
      p['estado'] = body['estado'];
      p['ultimaActualizacion'] = DateTime.now().toIso8601String();
      reportes.add({
        'puntoId': 1,
        'nombre': p['nombre'],
        'zona': p['zona'],
        'estado': body['estado'],
        'fecha': p['ultimaActualizacion'],
      });
      data = p;
    } else if (path == '/api/favorites') {
      if (request.method == 'PUT') favoritas.add(body['zona'] as String);
      if (request.method == 'DELETE') favoritas.remove(body['zona']);
      data = request.method == 'GET' ? favoritas.toList() : {'ok': true};
    } else if (path == '/api/reports') {
      data = reportes;
    } else {
      return http.Response('{"error":{"message":"no"}}', 404);
    }
    return http.Response(
      jsonEncode({'data': data}),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}

Future<void> abrirApp(
  WidgetTester tester, {
  AbastoRepository? repo,
  ApiFalsa? api,
  Size size = const Size(412, 880),
  double textScale = 1,
  bool tutorial = false,
  Sonido? sonido,
}) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    MyApp(
      repository: repo ?? MemoryAbastoRepository(),
      api: HttpAbastoRepository(
        'http://api.test',
        client: (api ?? ApiFalsa()).client,
      ),
      conexion: const Stream.empty(),
      splash: const Duration(milliseconds: 50),
      iteracionesPbkdf2: 20,
      tutorial: tutorial,
      sonido: sonido ?? SonidoSilencioso(),
    ),
  );
  await avanzar(tester, 30);
}

/// Avanza el reloj en pasos de 100 ms (la app tiene animaciones en bucle,
/// así que no se usa pumpAndSettle).
Future<void> avanzar(WidgetTester tester, [int pasos = 12]) async {
  for (var i = 0; i < pasos; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> tocar(WidgetTester tester, Finder f, [int pasos = 12]) async {
  await tester.ensureVisible(f.first);
  await tester.pump();
  await tester.tap(f.first);
  await avanzar(tester, pasos);
}

Future<void> escribir(WidgetTester tester, String label, String texto) async {
  final campo = find.descendant(
    of: find
        .ancestor(of: find.text(label), matching: find.byType(Column))
        .first,
    matching: find.byType(TextField),
  );
  await tester.enterText(campo.first, texto);
  await tester.pump();
}

Future<void> irATab(WidgetTester tester, String nombre) async {
  await tocar(
    tester,
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.byWidgetPredicate(
        (w) => w is Text && w.data?.toLowerCase() == nombre.toLowerCase(),
      ),
    ),
  );
}

/// Crea una cuenta local de ciudadano sin dejar la sesión abierta.
Future<void> crearCiudadano(
  MemoryAbastoRepository repo, {
  String nombre = 'Jhoel Mollo',
  String email = 'jhoel@correo.com',
  String password = 'Abasto2026!',
}) async {
  final auth = LocalAuthService(repo, iteraciones: 20);
  await auth.registrar(
    nombre: nombre,
    email: email,
    password: password,
    zona: 'Centro',
  );
  await auth.cerrarSesion();
}

Future<void> entrarLocal(
  WidgetTester tester,
  String email,
  String password,
) async {
  await escribir(tester, 'CORREO', email);
  await escribir(tester, 'CONTRASEÑA', password);
  await tocar(tester, find.text('Entrar'), 25);
}
