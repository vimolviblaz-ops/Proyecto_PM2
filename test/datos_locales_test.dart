import 'dart:io';

import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/models/punto_distribucion.dart';
import 'package:abasto_zona/models/reporte.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory directory;
  setUp(() async => directory = await Directory.systemTemp.createTemp('az_'));
  tearDown(() => directory.delete(recursive: true));

  test('v3 guarda coordenadas, detalles, ajustes, cola y caché', () async {
    final path = '${directory.path}/abasto.db';
    var repo = SqliteAbastoRepository(
      factory: databaseFactoryFfi,
      databasePath: path,
    );
    final puntos = await repo.cargarPuntos();
    expect(puntos.every((p) => p.tieneUbicacion), isTrue);
    await repo.reportar(
      2,
      'Poco stock',
      DateTime(2026, 12, 8, 9),
      detalle: const DetalleReporte(
        comentario: 'Fila corta',
        detalles: ['Hay fila', 'Solo efectivo'],
      ),
      autor: 'Keyra',
    );
    await repo.guardarAjuste('tema', 'oscuro');
    await repo.encolarReporte(
      ReportePendiente(puntoId: 3, estado: 'Agotado', fecha: DateTime(2026)),
    );
    await repo.guardarCache(puntos.take(2).toList());
    await repo.close();

    repo = SqliteAbastoRepository(
      factory: databaseFactoryFfi,
      databasePath: path,
    );
    try {
      final r = (await repo.cargarReportes()).single;
      expect(r.comentario, 'Fila corta');
      expect(r.detalles, ['Hay fila', 'Solo efectivo']);
      expect(r.autor, 'Keyra');
      expect(await repo.leerAjuste('tema'), 'oscuro');
      final cola = await repo.cargarCola();
      expect(cola.single.estado, 'Agotado');
      await repo.quitarDeCola(cola.single.id!);
      expect(await repo.cargarCola(), isEmpty);
      expect((await repo.leerCache()).map((p) => p.id), [1, 2]);
      await repo.guardarAjuste('tema', null);
      expect(await repo.leerAjuste('tema'), isNull);
    } finally {
      await repo.close();
    }
  });

  test('La migración desde v2 conserva reportes y añade coordenadas', () async {
    final path = '${directory.path}/v2.db';
    final db = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE puntos (id INTEGER PRIMARY KEY, nombre TEXT NOT NULL, zona TEXT NOT NULL, tipoInsumo TEXT NOT NULL, estado TEXT NOT NULL, precio REAL NOT NULL, horario TEXT NOT NULL, direccion TEXT NOT NULL, telefono TEXT NOT NULL, ultimaActualizacion TEXT NOT NULL)',
          );
          await db.execute('CREATE TABLE favoritas (zona TEXT PRIMARY KEY)');
          await db.execute(
            'CREATE TABLE reportes (id INTEGER PRIMARY KEY AUTOINCREMENT, puntoId INTEGER NOT NULL, nombre TEXT NOT NULL, zona TEXT NOT NULL, estado TEXT NOT NULL, fecha TEXT NOT NULL)',
          );
          await db.insert('puntos', {
            'id': 1,
            'nombre': 'Distribuidora del Norte',
            'zona': 'Cala Cala',
            'tipoInsumo': 'Garrafa GLP',
            'estado': 'Disponible',
            'precio': 22.5,
            'horario': '08:00 – 18:00',
            'direccion': 'Av. América, esq. Pando',
            'telefono': '70000001',
            'ultimaActualizacion': '2026-12-01T10:00:00.000',
          });
          await db.insert('reportes', {
            'puntoId': 1,
            'nombre': 'Distribuidora del Norte',
            'zona': 'Cala Cala',
            'estado': 'Agotado',
            'fecha': '2026-12-02T10:00:00.000',
          });
          await db.insert('favoritas', {'zona': 'Cala Cala'});
        },
      ),
    );
    await db.close();
    final repo = SqliteAbastoRepository(
      factory: databaseFactoryFfi,
      databasePath: path,
    );
    try {
      final todos = await repo.cargarPuntos();
      // Catálogo de ejemplo: se suman los 8 puntos de ejemplo nuevos.
      expect(todos.length, 9);
      final p = todos.first;
      expect(p.latitud, closeTo(-17.37, .01));
      expect(p.inventario, {'Agua': 'Poco stock'});
      expect(await repo.cargarResenas(), isNotEmpty);
      final r = (await repo.cargarReportes()).single;
      expect(r.estado, 'Agotado');
      expect(r.detalles, isEmpty);
      expect(await repo.cargarFavoritas(), {'Cala Cala'});
      expect(await repo.leerAjuste('x'), isNull);
      final id = await repo.crearUsuario({
        'nombre': 'Vecina',
        'email': 'vecina@correo.com',
        'hash': 'h',
        'sal': 's',
        'zona': 'Centro',
        'creado': '2026-12-09',
      });
      expect((await repo.usuarioPorId(id!))!['rol'], 'ciudadano');
    } finally {
      await repo.close();
    }
  });

  test(
    'v4: el administrador registra, edita y retira puntos en SQLite',
    () async {
      final repo = SqliteAbastoRepository(
        factory: databaseFactoryFfi,
        databasePath: '${directory.path}/admin.db',
      );
      try {
        final base = (await repo.cargarPuntos()).first;
        final nuevo = await repo.guardarPunto(
          PuntoDistribucion(
            nombre: 'Agua Tupuraya',
            zona: 'Centro',
            tipoInsumo: 'Agua',
            estado: 'Disponible',
            precio: 12,
            horario: '08:00–18:00',
            direccion: 'Av. Tupuraya 450',
            telefono: '70712345',
            ultimaActualizacion: '2026-12-09T08:00:00.000',
          ),
        );
        expect(nuevo.id, isNotNull);
        expect(nuevo.tieneUbicacion, isTrue);
        expect((await repo.cargarPuntos()).length, 17);
        final editado = await repo.guardarPunto(
          base.copia()..nombre = 'Nombre corregido',
        );
        expect(editado.latitud, base.latitud);
        expect(
          (await repo.cargarPuntos()).firstWhere((p) => p.id == base.id).nombre,
          'Nombre corregido',
        );
        await repo.eliminarPunto(nuevo.id!);
        expect((await repo.cargarPuntos()).length, 16);
        await repo.actualizarRolUsuario(1, 'administrador');
        expect(
          () => repo.actualizarRolUsuario(1, 'superusuario'),
          throwsArgumentError,
        );
      } finally {
        await repo.close();
      }
    },
  );
}
