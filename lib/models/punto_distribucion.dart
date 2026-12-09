// Primer commit de Alaitz
// Modelo que representa un punto de venta o repartidor

class PuntoDistribucion {
  int? id;
  int? propietarioId;
  String nombre;
  String zona;
  String tipoInsumo; // Garrafa GLP, Agua, Otros
  String estado; // Disponible, Poco stock, Agotado
  double precio;
  String horario;
  String direccion;
  String telefono;
  String ultimaActualizacion;

  PuntoDistribucion({
    this.id,
    this.propietarioId,
    required this.nombre,
    required this.zona,
    required this.tipoInsumo,
    required this.estado,
    required this.precio,
    required this.horario,
    required this.direccion,
    required this.telefono,
    required this.ultimaActualizacion,
  });

  // Para guardar en SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'zona': zona,
      'tipoInsumo': tipoInsumo,
      'estado': estado,
      'precio': precio,
      'horario': horario,
      'direccion': direccion,
      'telefono': telefono,
      'ultimaActualizacion': ultimaActualizacion,
    };
  }

  // Para leer desde SQLite
  factory PuntoDistribucion.fromMap(Map<String, dynamic> map) {
    return PuntoDistribucion(
      id: map['id'],
      propietarioId: map['propietarioId'] as int?,
      nombre: map['nombre'],
      zona: map['zona'],
      tipoInsumo: map['tipoInsumo'],
      estado: map['estado'],
      precio: (map['precio'] as num).toDouble(),
      horario: map['horario'],
      direccion: map['direccion'],
      telefono: map['telefono'],
      ultimaActualizacion: map['ultimaActualizacion'],
    );
  }
}
