/// Roles de la app.
///
/// * `invitado`: consulta puntos, mapa y estados. No reporta ni guarda zonas.
/// * `ciudadano` (se muestra como «Comprador»): busca insumos, reporta
///   estados, deja reseñas y quejas y guarda zonas sin conexión. El id se
///   mantiene `ciudadano` para no romper las cuentas ya creadas.
/// * `negocio`: tienda o distribuidor. Administra su propio punto (estado,
///   stock por sección, horario y contacto) y responde reseñas y quejas de
///   su tienda. No puede opinar sobre otros negocios.
/// * `administrador`: gestiona todo el catálogo, verifica tiendas, modera
///   reseñas, responde quejas, asigna roles y exporta datos.
abstract final class Rol {
  static const invitado = 'invitado';
  static const ciudadano = 'ciudadano';
  static const negocio = 'negocio';
  static const administrador = 'administrador';
  static const todos = [ciudadano, negocio, administrador];

  /// Roles que una persona puede elegir al registrarse.
  static const registrables = [ciudadano, negocio];

  static String etiqueta(String rol) => switch (rol) {
    administrador => 'Administrador',
    negocio => 'Negocio',
    invitado => 'Invitado',
    _ => 'Comprador',
  };
}

/// Persona que usa la app.
///
/// [modo] indica dónde vive la cuenta: `local` (SQLite del dispositivo),
/// `comunidad` (API con SQLite o Cloud Firestore) o `invitado`.
class Usuario {
  const Usuario({
    required this.id,
    required this.nombre,
    required this.email,
    required this.zona,
    this.modo = 'local',
    this.rol = Rol.ciudadano,
  });
  final int id;
  final String nombre, email, zona, modo, rol;

  bool get esInvitado => modo == 'invitado';
  bool get esAdmin => !esInvitado && rol == Rol.administrador;
  bool get esNegocio => !esInvitado && rol == Rol.negocio;
  bool get esComprador => !esInvitado && !esAdmin && !esNegocio;
  String get rolEfectivo => esInvitado ? Rol.invitado : rol;
  bool get esComunidad => modo == 'comunidad';

  String get primerNombre => nombre.trim().split(RegExp(r'\s+')).first;

  String get iniciales {
    final partes = nombre.trim().split(RegExp(r'\s+'));
    return partes
        .take(2)
        .map((p) => p.isEmpty ? '' : p[0])
        .join()
        .toUpperCase();
  }

  Usuario copyWith({String? zona, String? rol}) => Usuario(
    id: id,
    nombre: nombre,
    email: email,
    zona: zona ?? this.zona,
    modo: modo,
    rol: rol ?? this.rol,
  );

  static const invitado = Usuario(
    id: 0,
    nombre: 'Vecino',
    email: '',
    zona: 'Centro',
    modo: 'invitado',
    rol: Rol.invitado,
  );
}
