import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/punto_distribucion.dart';
import '../models/reporte.dart';
import 'abasto_repository.dart';

class ApiException implements Exception {
  const ApiException(this.message, [this.status, this.sinConexion = false]);
  final String message;
  final int? status;

  /// true cuando el servidor no respondió (sin red, caído o tiempo agotado).
  final bool sinConexion;
  @override
  String toString() => message;
}

class Cuenta {
  const Cuenta({
    required this.id,
    required this.nombre,
    required this.email,
    this.rol = 'ciudadano',
  });
  final int id;
  final String nombre, email, rol;
  bool get esAdmin => rol == 'administrador';
  factory Cuenta.fromMap(Map<String, dynamic> map) => Cuenta(
    id: map['id'] as int,
    nombre: map['nombre'] as String,
    email: map['email'] as String,
    rol: map['rol'] as String? ?? 'ciudadano',
  );
}

class HttpAbastoRepository extends AbastoRepository implements GestorPuntos {
  HttpAbastoRepository(String url, {http.Client? client})
    : baseUrl = url.replaceFirst(RegExp(r'/+$'), ''),
      _client = client ?? http.Client();
  final String baseUrl;
  final http.Client _client;
  String? _token;
  Cuenta? cuenta;
  PuntoDistribucion? ultimoPuntoReportado;
  @override
  bool get persistente => true;

  Future<dynamic> _request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'));
      request.headers['Accept'] = 'application/json';
      if (_token != null) request.headers['Authorization'] = 'Bearer $_token';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 15)),
      ).timeout(const Duration(seconds: 15));
      final value =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (response.statusCode >= 400) {
        if (response.statusCode == 401 && path != '/api/auth/login') {
          _token = null;
          cuenta = null;
        }
        throw ApiException(
          (value['error'] as Map?)?['message'] as String? ??
              'No se pudo completar la operación.',
          response.statusCode,
        );
      }
      return value['data'];
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'El servidor tardó demasiado. Intenta de nuevo.',
        null,
        true,
      );
    } on FormatException {
      throw const ApiException('El servidor devolvió una respuesta no válida.');
    } on http.ClientException {
      throw const ApiException(
        'No se pudo conectar con el servicio. Comprueba tu conexión.',
        null,
        true,
      );
    }
  }

  Future<void> autenticar({
    required String email,
    required String password,
    String? nombre,
  }) async {
    final data = await _request(
      'POST',
      nombre == null ? '/api/auth/login' : '/api/auth/register',
      {
        'email': email.trim(),
        'password': password,
        if (nombre != null) 'nombre': nombre.trim(),
      },
    );
    _token = data['token'] as String;
    cuenta = Cuenta.fromMap(Map<String, dynamic>.from(data['usuario'] as Map));
  }

  Future<void> cerrarSesion() async {
    try {
      if (_token != null) await _request('POST', '/api/auth/logout');
    } finally {
      _token = null;
      cuenta = null;
    }
  }

  /// Cambia la contraseña. El servidor cierra todas las sesiones y devuelve
  /// una nueva para este dispositivo.
  Future<void> cambiarPassword(String actual, String nueva) async {
    final data = await _request('POST', '/api/auth/password', {
      'actual': actual,
      'nueva': nueva,
    });
    _token = data['token'] as String;
    cuenta = Cuenta.fromMap(Map<String, dynamic>.from(data['usuario'] as Map));
  }

  /// Cierra la sesión en todos los dispositivos (este incluido).
  Future<void> cerrarTodas() async {
    try {
      if (_token != null) await _request('POST', '/api/auth/logout-all');
    } finally {
      _token = null;
      cuenta = null;
    }
  }

  /// Comprueba si la API responde (`GET /health`).
  Future<bool> disponible() async {
    try {
      final r = await _client
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 4));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  bool puedeEditar(PuntoDistribucion punto) =>
      cuenta != null && (cuenta!.esAdmin || punto.propietarioId == cuenta!.id);

  /// Todos los reportes de la comunidad, con su autor (solo administradores).
  Future<List<Reporte>> reportesAdmin() async =>
      (await _request('GET', '/api/admin/reports') as List)
          .map((r) => Reporte.fromMap(Map<String, dynamic>.from(r as Map)))
          .toList();

  @override
  Future<List<PuntoDistribucion>> cargarPuntos() async =>
      (await _request('GET', '/api/points') as List)
          .map(
            (p) =>
                PuntoDistribucion.fromMap(Map<String, dynamic>.from(p as Map)),
          )
          .toList();
  @override
  Future<Set<String>> cargarFavoritas() async => cuenta == null
      ? {}
      : Set<String>.from(await _request('GET', '/api/favorites') as List);
  @override
  Future<List<Reporte>> cargarReportes() async => cuenta == null
      ? []
      : (await _request('GET', '/api/reports') as List)
            .map((r) => Reporte.fromMap(Map<String, dynamic>.from(r as Map)))
            .toList();
  @override
  Future<void> guardarFavorita(String zona, bool favorita) async {
    await _request(favorita ? 'PUT' : 'DELETE', '/api/favorites', {
      'zona': zona,
    });
  }

  @override
  Future<void> reportar(
    int id,
    String estado,
    DateTime fecha, {
    DetalleReporte detalle = const DetalleReporte(),
    String autor = '',
  }) async {
    final data = await _request('POST', '/api/points/$id/reports', {
      'estado': estado,
      if (detalle.foto.isNotEmpty) 'foto': detalle.foto,
    });
    ultimoPuntoReportado = PuntoDistribucion.fromMap(
      Map<String, dynamic>.from(data as Map),
    );
  }

  @override
  Future<PuntoDistribucion> guardarPunto(PuntoDistribucion punto) async {
    final data = await _request(
      punto.id == null ? 'POST' : 'PUT',
      punto.id == null ? '/api/points' : '/api/points/${punto.id}',
      punto.toMap(),
    );
    return PuntoDistribucion.fromMap(Map<String, dynamic>.from(data as Map));
  }

  @override
  Future<void> eliminarPunto(int id) async {
    await _request('DELETE', '/api/points/$id');
  }

  void close() => _client.close();
}
