// Modelo de datos de AbastoZona.
// Autoría original: Alaitz Keyra Felipez Ledezma (Tarea 1).
// Entrega final: se añaden coordenadas para el mapa y utilidades de tiempo.

/// Punto de venta o repartidor de gas GLP, agua u otros insumos básicos.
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
  double? latitud;
  double? longitud;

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
    this.latitud,
    this.longitud,
  });

  /// Para guardar en SQLite y enviar a la API.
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
      'latitud': latitud,
      'longitud': longitud,
    };
  }

  /// Para leer desde SQLite o desde la API.
  factory PuntoDistribucion.fromMap(Map<String, dynamic> map) {
    return PuntoDistribucion(
      id: map['id'] as int?,
      propietarioId: map['propietarioId'] as int?,
      nombre: map['nombre'] as String,
      zona: map['zona'] as String,
      tipoInsumo: map['tipoInsumo'] as String,
      estado: map['estado'] as String,
      precio: (map['precio'] as num).toDouble(),
      horario: map['horario'] as String,
      direccion: map['direccion'] as String,
      telefono: map['telefono'] as String,
      ultimaActualizacion: map['ultimaActualizacion'] as String,
      latitud: (map['latitud'] as num?)?.toDouble(),
      longitud: (map['longitud'] as num?)?.toDouble(),
    );
  }

  PuntoDistribucion copia() =>
      PuntoDistribucion.fromMap(toMap())..propietarioId = propietarioId;

  DateTime? get fechaActualizacion => DateTime.tryParse(ultimaActualizacion);

  bool get tieneUbicacion => latitud != null && longitud != null;
}

/// Texto relativo corto: "hace 12 min", "hace 3 h", "hace 2 d".
String haceCuanto(DateTime? fecha, {DateTime? ahora}) {
  if (fecha == null) return 'sin fecha';
  final diff = (ahora ?? DateTime.now()).difference(fecha);
  if (diff.inMinutes < 1) return 'hace instantes';
  if (diff.inMinutes < 60) return 'hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'hace ${diff.inHours} h';
  return 'hace ${diff.inDays} d';
}
