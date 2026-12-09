import 'dart:io';

import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  test(
    'SQLite conserva favoritas, reportes y fecha al cerrar y reabrir',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'abastozona_test_',
      );
      final path = '${directory.path}/abasto.db';
      var repository = SqliteAbastoRepository(
        factory: databaseFactoryFfi,
        databasePath: path,
      );
      try {
        expect((await repository.cargarPuntos()).length, 16);
        await repository.guardarFavorita('Cala Cala', true);
        await repository.guardarFavorita('Cala Cala', true);
        final date = DateTime(2026, 12, 4, 10, 15);
        await repository.reportar(1, 'Agotado', date);
        await repository.close();
        repository = SqliteAbastoRepository(
          factory: databaseFactoryFfi,
          databasePath: path,
        );
        final points = await repository.cargarPuntos();
        expect(
          points.length,
          16,
          reason: 'La reapertura no duplica los datos de ejemplo',
        );
        expect(points.first.estado, 'Agotado');
        expect(points.first.ultimaActualizacion, date.toIso8601String());
        final reportes = await repository.cargarReportes();
        expect(reportes.single.puntoId, 1);
        expect(reportes.single.estado, 'Agotado');
        expect(reportes.single.fecha, date);
        expect(await repository.cargarFavoritas(), {'Cala Cala'});
        await repository.guardarFavorita('Cala Cala', false);
        expect(await repository.cargarFavoritas(), isEmpty);
        await expectLater(
          repository.reportar(1, 'Inválido', date),
          throwsArgumentError,
        );
        await expectLater(
          repository.reportar(999, 'Disponible', date),
          throwsStateError,
        );
        expect(
          (await repository.cargarReportes()).length,
          1,
          reason: 'Un reporte fallido no genera historial',
        );
      } finally {
        await repository.close();
        await directory.delete(recursive: true);
      }
    },
  );

  test('La migración desde v1 conserva catálogo y favoritas', () async {
    final directory = await Directory.systemTemp.createTemp(
      'abasto_migration_',
    );
    final path = '${directory.path}/abasto.db';
    final db = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE puntos (id INTEGER PRIMARY KEY, nombre TEXT NOT NULL, zona TEXT NOT NULL, tipoInsumo TEXT NOT NULL, estado TEXT NOT NULL, precio REAL NOT NULL, horario TEXT NOT NULL, direccion TEXT NOT NULL, telefono TEXT NOT NULL, ultimaActualizacion TEXT NOT NULL)',
          );
          await db.execute('CREATE TABLE favoritas (zona TEXT PRIMARY KEY)');
          await db.insert('favoritas', {'zona': 'Centro'});
          await db.insert('puntos', {
            'id': 1,
            'nombre': 'Punto existente',
            'zona': 'Centro',
            'tipoInsumo': 'Agua',
            'estado': 'Poco stock',
            'precio': 10.0,
            'horario': '08:00 – 18:00',
            'direccion': 'Calle existente',
            'telefono': '70000000',
            'ultimaActualizacion': '2026-12-01T10:00:00.000',
          });
        },
      ),
    );
    await db.close();
    final repository = SqliteAbastoRepository(
      factory: databaseFactoryFfi,
      databasePath: path,
    );
    try {
      expect(
        (await repository.cargarPuntos()).single.nombre,
        'Punto existente',
      );
      expect(await repository.cargarFavoritas(), {'Centro'});
      expect(await repository.cargarReportes(), isEmpty);
      await repository.reportar(1, 'Disponible', DateTime(2026, 12, 4));
      expect((await repository.cargarReportes()).single.estado, 'Disponible');
    } finally {
      await repository.close();
      await directory.delete(recursive: true);
    }
  });
}
