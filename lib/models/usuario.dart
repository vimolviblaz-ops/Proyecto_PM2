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
  });
  final int id;
  final String nombre, email, zona, modo;

  bool get esInvitado => modo == 'invitado';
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

  Usuario copyWith({String? zona}) => Usuario(
    id: id,
    nombre: nombre,
    email: email,
    zona: zona ?? this.zona,
    modo: modo,
  );

  static const invitado = Usuario(
    id: 0,
    nombre: 'Vecino',
    email: '',
    zona: 'Centro',
    modo: 'invitado',
  );
}
