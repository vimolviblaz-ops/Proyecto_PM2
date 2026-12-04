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
        expect((await repository.cargarPuntos()).length, 8);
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
          8,
          reason: 'La reapertura no duplica los datos de ejemplo',
        );
        expect(points.first.estado, 'Agotado');
        expect(points.first.ultimaActualizacion, date.toIso8601String());
        expect(await repository.cargarFavoritas(), {'Cala Cala'});
        await repository.guardarFavorita('Cala Cala', false);
        expect(await repository.cargarFavoritas(), isEmpty);
        await expectLater(
          repository.reportar(1, 'Inválido', date),
          throwsArgumentError,
        );
      } finally {
        await repository.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
