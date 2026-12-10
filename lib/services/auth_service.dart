import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../data/demo_data.dart';
import '../database/abasto_repository.dart';
import '../database/http_abasto_repository.dart';
import '../models/usuario.dart';

class AuthException implements Exception {
  const AuthException(this.message, {this.campo});
  final String message;

  /// Campo del formulario que provocó el error (`email`, `password`...).
  final String? campo;
  @override
  String toString() => message;
}

final _emailValido = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

/// Valida nombre, correo y contraseña igual en cuentas locales y Comunidad.
void validarRegistro({
  required String nombre,
  required String email,
  required String password,
  int minPassword = 8,
}) {
  if (nombre.trim().length < 2) {
    throw const AuthException('Escribe tu nombre.', campo: 'nombre');
  }
  if (nombre.trim().length > 80) {
    throw const AuthException(
      'El nombre admite hasta 80 caracteres.',
      campo: 'nombre',
    );
  }
  if (!RegExp(r"^[\p{L} .'-]+$", unicode: true).hasMatch(nombre.trim())) {
    throw const AuthException(
      'El nombre solo puede tener letras, espacios y guiones.',
      campo: 'nombre',
    );
  }
  validarEmail(email);
  validarPasswordNueva(password, minPassword: minPassword);
}

/// Reglas de una contraseña nueva (registro y cambio de contraseña).
void validarPasswordNueva(String password, {int minPassword = 8}) {
  if (password.length < minPassword) {
    throw AuthException(
      'La contraseña debe tener al menos $minPassword caracteres.',
      campo: 'password',
    );
  }
  if (password.length > 128) {
    throw const AuthException(
      'La contraseña admite hasta 128 caracteres.',
      campo: 'password',
    );
  }
  if (!RegExp(r'[A-Za-z]').hasMatch(password) ||
      !RegExp(r'\d').hasMatch(password)) {
    throw const AuthException(
      'Usa letras y al menos un número en la contraseña.',
      campo: 'password',
    );
  }
}

void validarEmail(String email) {
  if (!_emailValido.hasMatch(email.trim())) {
    throw const AuthException('Ingresa un correo válido.', campo: 'email');
  }
}

void validarPasswordLogin(String password) {
  if (password.isEmpty) {
    throw const AuthException('Escribe tu contraseña.', campo: 'password');
  }
  if (password.length > 128) {
    throw const AuthException(
      'La contraseña admite hasta 128 caracteres.',
      campo: 'password',
    );
  }
}

/// Fuerza de contraseña de 0 a 1 para la barra del registro.
double fuerzaPassword(String p) {
  if (p.isEmpty) return 0;
  var puntos = 0.0;
  if (p.length >= 8) puntos += .3;
  if (p.length >= 12) puntos += .2;
  if (RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'[a-z]').hasMatch(p)) {
    puntos += .2;
  }
  if (RegExp(r'\d').hasMatch(p)) puntos += .15;
  if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) puntos += .15;
  return puntos.clamp(.08, 1);
}

/// PBKDF2-HMAC-SHA256. Se implementa con `package:crypto` para que funcione
/// igual en Android, web y escritorio sin plugins nativos.
List<int> pbkdf2(List<int> password, List<int> salt, int iterations) {
  final hmac = Hmac(sha256, password);
  final bloque = Uint8List.fromList([...salt, 0, 0, 0, 1]);
  var u = hmac.convert(bloque).bytes;
  final resultado = List<int>.of(u);
  for (var i = 1; i < iterations; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < resultado.length; j++) {
      resultado[j] ^= u[j];
    }
  }
  return resultado;
}

/// Cuentas guardadas en el SQLite del dispositivo. La contraseña nunca se
/// guarda: solo su derivación PBKDF2 con una sal aleatoria por cuenta.
class LocalAuthService {
  LocalAuthService(this.almacen, {this.iteraciones = 12000, Random? random})
    : _random = random ?? Random.secure();
  final AlmacenLocal almacen;
  final int iteraciones;
  final Random _random;
  static const _claveSesion = 'sesion_usuario';

  String _hash(String password, String sal) => base64Encode(
    pbkdf2(utf8.encode(password), base64Decode(sal), iteraciones),
  );

  Usuario _desdeFila(Map<String, Object?> f) => Usuario(
    id: f['id'] as int,
    nombre: f['nombre'] as String,
    email: f['email'] as String,
    zona: f['zona'] as String,
    rol: (f['rol'] as String?) ?? Rol.ciudadano,
  );

  /// Cuentas de demostración para presentar la app, una por rol. Se crean
  /// una sola vez en cada dispositivo.
  static const adminDemoEmail = 'admin@abastozona.bo';
  static const adminDemoPassword = 'Admin.Cocha2026';
  static const negocioDemoEmail = 'tienda@abastozona.bo';
  static const negocioDemoPassword = 'Tienda.Cocha2026';
  static const compradorDemoEmail = 'vecino@abastozona.bo';
  static const compradorDemoPassword = 'Vecino.Cocha2026';

  /// Punto de ejemplo que administra la cuenta de negocio de demostración
  /// (Almacén La Vecina).
  static const negocioDemoPuntoId = 4;

  Future<int?> _crearDemo(
    String nombre,
    String email,
    String password,
    String rol,
  ) async {
    final sal = base64Encode(List.generate(16, (_) => _random.nextInt(256)));
    return almacen.crearUsuario({
      'nombre': nombre,
      'email': email,
      'hash': _hash(password, sal),
      'sal': sal,
      'zona': 'Centro',
      'rol': rol,
      'creado': DateTime.now().toIso8601String(),
    });
  }

  Future<void> asegurarAdministrador() async {
    final usuarios = await almacen.listarUsuarios();
    if (usuarios.any((u) => u['rol'] == Rol.administrador)) return;
    final existente = await almacen.buscarUsuario(adminDemoEmail);
    if (existente != null) {
      await almacen.actualizarRolUsuario(
        existente['id'] as int,
        Rol.administrador,
      );
      return;
    }
    await _crearDemo(
      'Administración AbastoZona',
      adminDemoEmail,
      adminDemoPassword,
      Rol.administrador,
    );
  }

  /// Administrador, negocio (dueño de Almacén La Vecina) y comprador de
  /// demostración. Solo se crea la cuenta que todavía no exista.
  Future<void> asegurarCuentasDemo() async {
    await asegurarAdministrador();
    if (await almacen.buscarUsuario(negocioDemoEmail) == null) {
      final id = await _crearDemo(
        'Rosa Almacén La Vecina',
        negocioDemoEmail,
        negocioDemoPassword,
        Rol.negocio,
      );
      if (id != null) {
        await almacen.asignarPropietario(negocioDemoPuntoId, id);
      }
    }
    if (await almacen.buscarUsuario(compradorDemoEmail) == null) {
      await _crearDemo(
        'Vecino Comprador',
        compradorDemoEmail,
        compradorDemoPassword,
        Rol.ciudadano,
      );
    }
  }

  Future<List<Usuario>> usuarios() async =>
      (await almacen.listarUsuarios()).map(_desdeFila).toList();

  /// Cambia el rol de otra cuenta. Solo un administrador puede hacerlo y
  /// nunca puede quitarse el rol a sí mismo, para no dejar la app sin
  /// administrador.
  Future<void> cambiarRol(Usuario quien, int id, String rol) async {
    if (!quien.esAdmin) {
      throw const AuthException('Solo un administrador puede cambiar roles.');
    }
    if (quien.id == id) {
      throw const AuthException('No puedes cambiar tu propio rol.');
    }
    await almacen.actualizarRolUsuario(id, rol);
  }

  Future<Usuario?> sesionActual() async {
    final id = int.tryParse(await almacen.leerAjuste(_claveSesion) ?? '');
    if (id == null) return null;
    final fila = await almacen.usuarioPorId(id);
    return fila == null ? null : _desdeFila(fila);
  }

  Future<Usuario> registrar({
    required String nombre,
    required String email,
    required String password,
    required String zona,
    String rol = Rol.ciudadano,
  }) async {
    validarRegistro(nombre: nombre, email: email, password: password);
    if (!Rol.registrables.contains(rol)) {
      throw const AuthException('Elige si compras o tienes un negocio.');
    }
    if (!zonas.skip(1).contains(zona)) {
      throw const AuthException('Elige tu zona principal.', campo: 'zona');
    }
    final correo = email.trim().toLowerCase();
    final sal = base64Encode(List.generate(16, (_) => _random.nextInt(256)));
    final id = await almacen.crearUsuario({
      'nombre': nombre.trim(),
      'email': correo,
      'hash': _hash(password, sal),
      'sal': sal,
      'zona': zona,
      'rol': rol,
      'creado': DateTime.now().toIso8601String(),
    });
    if (id == null) {
      throw const AuthException(
        'Ya existe una cuenta con ese correo en este dispositivo.',
        campo: 'email',
      );
    }
    await almacen.guardarAjuste(_claveSesion, '$id');
    return Usuario(
      id: id,
      nombre: nombre.trim(),
      email: correo,
      zona: zona,
      rol: rol,
    );
  }

  Future<Usuario> iniciarSesion(String email, String password) async {
    validarEmail(email);
    validarPasswordLogin(password);
    final fila = await almacen.buscarUsuario(email.trim().toLowerCase());
    final esperado = fila?['hash'] as String?;
    final calculado = _hash(password, (fila?['sal'] as String?) ?? 'AAAA');
    if (fila == null || !_igualTiempoConstante(esperado!, calculado)) {
      throw const AuthException(
        'Correo o contraseña incorrectos.',
        campo: 'password',
      );
    }
    await almacen.guardarAjuste(_claveSesion, '${fila['id']}');
    return _desdeFila(fila);
  }

  Future<void> cambiarZona(Usuario usuario, String zona) =>
      almacen.actualizarZonaUsuario(usuario.id, zona);

  Future<void> cerrarSesion() => almacen.guardarAjuste(_claveSesion, null);

  Future<Map<String, Object?>> _verificar(Usuario u, String password) async {
    final fila = await almacen.usuarioPorId(u.id);
    if (fila == null ||
        !_igualTiempoConstante(
          fila['hash'] as String,
          _hash(password, fila['sal'] as String),
        )) {
      throw const AuthException(
        'La contraseña actual no es correcta.',
        campo: 'actual',
      );
    }
    return fila;
  }

  /// Cambia la contraseña con una sal nueva. Pide la actual.
  Future<void> cambiarPassword(Usuario u, String actual, String nueva) async {
    await _verificar(u, actual);
    if (actual == nueva) {
      throw const AuthException(
        'La contraseña nueva debe ser distinta de la actual.',
        campo: 'nueva',
      );
    }
    try {
      validarPasswordNueva(nueva);
    } on AuthException catch (e) {
      throw AuthException(e.message, campo: 'nueva');
    }
    final sal = base64Encode(List.generate(16, (_) => _random.nextInt(256)));
    await almacen.actualizarCredenciales(u.id, _hash(nueva, sal), sal);
  }

  /// Elimina la cuenta local después de confirmar la contraseña.
  Future<void> eliminarCuenta(Usuario u, String password) async {
    await _verificar(u, password);
    await almacen.eliminarUsuario(u.id);
    await cerrarSesion();
  }

  static bool _igualTiempoConstante(String a, String b) {
    if (a.length != b.length) return false;
    var r = 0;
    for (var i = 0; i < a.length; i++) {
      r |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return r == 0;
  }
}

/// Cuentas de Comunidad: la API propia (SQLite o Cloud Firestore en el
/// servidor). La zona principal se recuerda en el dispositivo.
class ComunidadAuthService {
  ComunidadAuthService(this.api, this.almacen);
  final HttpAbastoRepository api;
  final AlmacenLocal almacen;

  Future<Usuario> _usuario() async {
    final c = api.cuenta!;
    final zona = await almacen.leerAjuste('zona_comunidad_${c.email}');
    return Usuario(
      id: c.id,
      nombre: c.nombre,
      email: c.email,
      zona: zona ?? 'Centro',
      modo: 'comunidad',
      rol: c.rol,
    );
  }

  Future<Usuario> iniciarSesion(String email, String password) async {
    validarEmail(email);
    validarPasswordLogin(password);
    try {
      await api.autenticar(email: email, password: password);
    } on ApiException catch (e) {
      throw AuthException(e.message, campo: e.sinConexion ? null : 'password');
    }
    return _usuario();
  }

  Future<Usuario> registrar({
    required String nombre,
    required String email,
    required String password,
    required String zona,
  }) async {
    validarRegistro(
      nombre: nombre,
      email: email,
      password: password,
      minPassword: 10,
    );
    try {
      await api.autenticar(email: email, password: password, nombre: nombre);
    } on ApiException catch (e) {
      throw AuthException(e.message, campo: e.sinConexion ? null : 'email');
    }
    await almacen.guardarAjuste('zona_comunidad_${api.cuenta!.email}', zona);
    return _usuario();
  }

  Future<void> cambiarZona(Usuario u, String zona) =>
      almacen.guardarAjuste('zona_comunidad_${u.email}', zona);

  Future<void> cambiarPassword(String actual, String nueva) async {
    try {
      validarPasswordNueva(nueva, minPassword: 10);
    } on AuthException catch (e) {
      throw AuthException(e.message, campo: 'nueva');
    }
    try {
      await api.cambiarPassword(actual, nueva);
    } on ApiException catch (e) {
      throw AuthException(e.message, campo: e.sinConexion ? null : 'actual');
    }
  }

  Future<void> cerrarTodas() async {
    try {
      await api.cerrarTodas();
    } on ApiException catch (e) {
      throw AuthException(e.message);
    }
  }

  Future<void> cerrarSesion() async {
    try {
      await api.cerrarSesion();
    } on ApiException {
      // Sin conexión: la sesión del cliente se descarta igualmente.
    }
  }
}
