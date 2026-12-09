import 'dart:convert';
import 'dart:io';

import 'package:abasto_zona/database/http_abasto_repository.dart';
import 'package:abasto_zona/models/punto_distribucion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Flutter conecta dos cuentas al backend real y conserva datos entre sesiones', () async {
    final directory = await Directory.systemTemp.createTemp(
      'abasto_flutter_api_',
    );
    final process = await Process.start(
      'node',
      ['backend/server.mjs'],
      environment: {'PORT': '0', 'ABASTO_DB': '${directory.path}/test.sqlite'},
    );
    final errors = <String>[];
    process.stderr.transform(utf8.decoder).listen(errors.add);
    final clients = <HttpAbastoRepository>[];
    try {
      final line = await process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .firstWhere((line) => line.startsWith('AbastoZona API: '))
          .timeout(const Duration(seconds: 10));
      final url = line.substring('AbastoZona API: '.length);
      final owner = HttpAbastoRepository(url),
          neighbor = HttpAbastoRepository(url);
      clients.addAll([owner, neighbor]);
      expect(await owner.cargarPuntos(), isEmpty);
      await owner.autenticar(
        email: 'owner@example.test',
        password: 'PruebaSegura2026!',
        nombre: 'Propietario de prueba',
      );
      await neighbor.autenticar(
        email: 'neighbor@example.test',
        password: 'PruebaSegura2026!',
        nombre: 'Vecino de prueba',
      );
      final saved = await owner.guardarPunto(
        PuntoDistribucion(
          nombre: 'Punto de integración Flutter',
          zona: 'Centro',
          tipoInsumo: 'Agua',
          estado: 'Disponible',
          precio: 12.5,
          horario: '08:00–18:00',
          direccion: 'Dirección de prueba 123',
          telefono: '70000000',
          ultimaActualizacion: DateTime.now().toIso8601String(),
        ),
      );
      expect(saved.id, isNotNull);
      expect(owner.puedeEditar(saved), isTrue);
      expect(neighbor.puedeEditar(saved), isFalse);
      expect((await neighbor.cargarPuntos()).single.nombre, saved.nombre);
      await expectLater(
        neighbor.eliminarPunto(saved.id!),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 403)),
      );
      await neighbor.reportar(saved.id!, 'Poco stock', DateTime(2000));
      expect((await owner.cargarPuntos()).single.estado, 'Poco stock');
      expect((await neighbor.cargarReportes()).single.estado, 'Poco stock');
      expect(
        neighbor.ultimoPuntoReportado!.ultimaActualizacion,
        isNot(startsWith('2000')),
        reason: 'El servidor controla las fechas',
      );
      await neighbor.guardarFavorita('Centro', true);
      await neighbor.cerrarSesion();
      expect(await neighbor.cargarFavoritas(), isEmpty);
      await neighbor.autenticar(
        email: 'neighbor@example.test',
        password: 'PruebaSegura2026!',
      );
      expect(await neighbor.cargarFavoritas(), {'Centro'});
      expect((await neighbor.cargarReportes()).length, 1);
      saved.nombre = 'Punto editado desde Flutter';
      final edited = await owner.guardarPunto(saved);
      expect(edited.nombre, saved.nombre);
      expect(
        edited.estado,
        'Poco stock',
        reason: 'Editar no pisa reportes de otro usuario',
      );
      await owner.eliminarPunto(saved.id!);
      expect(await neighbor.cargarPuntos(), isEmpty);
      expect((await neighbor.cargarReportes()).length, 1);
    } finally {
      for (final client in clients) {
        client.close();
      }
      process.kill();
      await process.exitCode;
      await directory.delete(recursive: true);
    }
  }, timeout: const Timeout(Duration(seconds: 40)));
}
