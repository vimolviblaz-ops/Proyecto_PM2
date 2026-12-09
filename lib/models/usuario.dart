/// Roles de la app.
///
/// * `invitado`: consulta puntos, mapa y estados. No reporta ni guarda zonas.
/// * `ciudadano`: además reporta estados, guarda zonas sin conexión y ve su
///   historial. En Comunidad también registra y edita sus propios puntos.
/// * `administrador`: además gestiona todo el catálogo (crear, editar,
///   retirar), revisa todos los reportes y asigna roles.
abstract final class Rol {
  static const invitado = 'invitado';
  static const ciudadano = 'ciudadano';
  static const administrador = 'administrador';
  static const todos = [ciudadano, administrador];

  static String etiqueta(String rol) => switch (rol) {
    administrador => 'Administrador',
    invitado => 'Invitado',
    _ => 'Ciudadano',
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
