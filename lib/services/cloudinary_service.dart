// Fotos de evidencia en Cloudinary.
//
// La app sube la imagen directamente a Cloudinary con un «upload preset» sin
// firma, así no hace falta guardar ninguna clave secreta en el celular. Solo
// se guarda la URL pública (secure_url) junto al reporte.
//
// Configuración: por defecto la cuenta del equipo (swyberc0, preset sin firma
// proyecto-movil). Para usar otra cuenta:
//   flutter run --dart-define=CLOUDINARY_CLOUD_NAME=<cloud name> \
//               --dart-define=CLOUDINARY_UPLOAD_PRESET=<preset sin firma>
//
// En la consola de Cloudinary: Settings → Upload → Upload presets → Add
// upload preset, con «Signing mode: Unsigned» y la carpeta abastozona.

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Error al subir una foto, con un mensaje listo para mostrar.
class CloudinaryException implements Exception {
  const CloudinaryException(this.message);
  final String message;
  @override
  String toString() => message;
}

class CloudinaryService {
  CloudinaryService({
    http.Client? client,
    String? cloudName,
    String? uploadPreset,
    this.timeout = const Duration(seconds: 40),
  }) : _client = client ?? http.Client(),
       cloudName = cloudName ?? _cloudNameEnv,
       uploadPreset = uploadPreset ?? _presetEnv;

  // Cuenta del equipo por defecto; ninguno de los dos datos es secreto.
  static const _cloudNameEnv = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: 'swyberc0',
  );
  static const _presetEnv = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
    defaultValue: 'proyecto-movil',
  );

  /// Tamaño máximo aceptado antes de subir (las fotos ya se reducen al
  /// elegirlas, esto es solo un tope de seguridad).
  static const maxBytes = 8 * 1024 * 1024;

  /// Carpeta de Cloudinary donde quedan las fotos de los reportes.
  static const carpetaReportes = 'abastozona/reportes';

  final http.Client _client;
  final String cloudName, uploadPreset;
  final Duration timeout;

  /// Si la app se compiló con los datos de Cloudinary.
  bool get configurado => cloudName.isNotEmpty && uploadPreset.isNotEmpty;

  /// Sube [bytes] y devuelve la URL https de la imagen.
  Future<String> subirImagen(
    Uint8List bytes, {
    String nombre = 'reporte.jpg',
    String carpeta = carpetaReportes,
  }) async {
    if (!configurado) {
      throw const CloudinaryException(
        'Las fotos no están activadas en esta versión de la app.',
      );
    }
    if (bytes.isEmpty) throw const CloudinaryException('La foto está vacía.');
    if (bytes.length > maxBytes) {
      throw const CloudinaryException('La foto pesa más de 8 MB.');
    }
    final request =
        http.MultipartRequest(
            'POST',
            Uri.https('api.cloudinary.com', '/v1_1/$cloudName/image/upload'),
          )
          ..fields['upload_preset'] = uploadPreset
          ..fields['folder'] = carpeta
          ..files.add(
            http.MultipartFile.fromBytes('file', bytes, filename: nombre),
          );
    final http.Response respuesta;
    try {
      respuesta = await http.Response.fromStream(
        await _client.send(request).timeout(timeout),
      );
    } catch (_) {
      throw const CloudinaryException(
        'No se pudo subir la foto. Revisa tu conexión e inténtalo de nuevo.',
      );
    }
    final Object? cuerpo;
    try {
      cuerpo = jsonDecode(respuesta.body);
    } catch (_) {
      throw const CloudinaryException('Cloudinary respondió algo inesperado.');
    }
    if (respuesta.statusCode != 200 || cuerpo is! Map) {
      final detalle = cuerpo is Map && cuerpo['error'] is Map
          ? (cuerpo['error'] as Map)['message']
          : null;
      throw CloudinaryException(
        'Cloudinary rechazó la foto${detalle is String ? ': $detalle' : '.'}',
      );
    }
    final url = cuerpo['secure_url'];
    if (url is! String || !esUrlCloudinary(url)) {
      throw const CloudinaryException('Cloudinary no devolvió la dirección.');
    }
    return url;
  }

  /// Solo se aceptan imágenes servidas por Cloudinary por https.
  static bool esUrlCloudinary(String url) =>
      url.length <= 500 &&
      RegExp(
        r'^https://res\.cloudinary\.com/[A-Za-z0-9_-]+/image/upload/[^\s]+$',
      ).hasMatch(url);

  /// Versión liviana de la foto para listas: formato y calidad automáticos y
  /// [ancho] en píxeles. Las URL que no son de Cloudinary quedan igual.
  static String miniatura(String url, {int ancho = 640}) {
    if (!esUrlCloudinary(url)) return url;
    return url.replaceFirst(
      '/image/upload/',
      '/image/upload/f_auto,q_auto,c_limit,w_$ancho/',
    );
  }

  void close() => _client.close();
}
