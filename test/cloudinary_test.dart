import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/models/reporte.dart';
import 'package:abasto_zona/services/cloudinary_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _url =
    'https://res.cloudinary.com/abastozona/image/upload/v1/abastozona/reportes/fila.jpg';

void main() {
  sqfliteFfiInit();
  final foto = Uint8List.fromList(List.filled(64, 7));

  test('Sube la foto con el preset sin firma y devuelve la URL', () async {
    late http.BaseRequest enviada;
    late String cuerpo;
    final servicio = CloudinaryService(
      cloudName: 'abastozona',
      uploadPreset: 'reportes_sin_firma',
      client: MockClient.streaming((request, body) async {
        enviada = request;
        cuerpo = latin1.decode(await body.toBytes());
        return http.StreamedResponse(
          Stream.value(utf8.encode(jsonEncode({'secure_url': _url}))),
          200,
        );
      }),
    );
    expect(servicio.configurado, isTrue);
    expect(await servicio.subirImagen(foto, nombre: 'fila.jpg'), _url);
    expect(
      enviada.url.toString(),
      'https://api.cloudinary.com/v1_1/abastozona/image/upload',
    );
    expect(cuerpo, contains('reportes_sin_firma'));
    expect(cuerpo, contains(CloudinaryService.carpetaReportes));
    expect(cuerpo, contains('filename="fila.jpg"'));
  });

  test('Explica los errores de Cloudinary y de configuración', () async {
    final rechazo = CloudinaryService(
      cloudName: 'abastozona',
      uploadPreset: 'mal',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {'message': 'Upload preset not found'},
          }),
          400,
        ),
      ),
    );
    await expectLater(
      rechazo.subirImagen(foto),
      throwsA(
        isA<CloudinaryException>().having(
          (e) => e.message,
          'message',
          contains('Upload preset not found'),
        ),
      ),
    );
    final sinRed = CloudinaryService(
      cloudName: 'abastozona',
      uploadPreset: 'p',
      client: MockClient((_) async => throw const SocketException('sin red')),
    );
    await expectLater(
      sinRed.subirImagen(foto),
      throwsA(isA<CloudinaryException>()),
    );
    final sinConfigurar = CloudinaryService(cloudName: '', uploadPreset: '');
    expect(sinConfigurar.configurado, isFalse);
    await expectLater(
      sinConfigurar.subirImagen(foto),
      throwsA(isA<CloudinaryException>()),
    );
    final ajena = CloudinaryService(
      cloudName: 'abastozona',
      uploadPreset: 'p',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'secure_url': 'https://otro.test/x.jpg'}),
          200,
        ),
      ),
    );
    await expectLater(
      ajena.subirImagen(foto),
      throwsA(isA<CloudinaryException>()),
    );
  });

  test('Miniatura con formato y calidad automáticos', () {
    expect(
      CloudinaryService.miniatura(_url, ancho: 300),
      'https://res.cloudinary.com/abastozona/image/upload/f_auto,q_auto,c_limit,w_300/v1/abastozona/reportes/fila.jpg',
    );
    expect(
      CloudinaryService.miniatura('https://otro.test/x.jpg'),
      'https://otro.test/x.jpg',
    );
    expect(
      CloudinaryService.esUrlCloudinary(
        'http://res.cloudinary.com/a/image/upload/x',
      ),
      isFalse,
    );
  });

  test('SQLite guarda la foto del reporte y la conserva al reabrir', () async {
    final directory = await Directory.systemTemp.createTemp('abasto_foto_');
    final path = '${directory.path}/abasto.db';
    var repository = SqliteAbastoRepository(
      factory: databaseFactoryFfi,
      databasePath: path,
    );
    try {
      await repository.reportar(
        1,
        'Agotado',
        DateTime(2026, 12, 10, 9),
        detalle: const DetalleReporte(comentario: 'Hay fila', foto: _url),
      );
      await repository.reportar(2, 'Disponible', DateTime(2026, 12, 10, 10));
      await repository.close();
      repository = SqliteAbastoRepository(
        factory: databaseFactoryFfi,
        databasePath: path,
      );
      final reportes = await repository.cargarReportes();
      expect(reportes.map((r) => r.foto), ['', _url]);
    } finally {
      await repository.close();
      await directory.delete(recursive: true);
    }
  });
}
