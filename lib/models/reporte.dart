class Reporte {
  const Reporte({
    required this.puntoId,
    required this.nombre,
    required this.zona,
    required this.estado,
    required this.fecha,
  });
  final int puntoId;
  final String nombre, zona, estado;
  final DateTime fecha;

  Map<String, Object> toMap() => {
    'puntoId': puntoId,
    'nombre': nombre,
    'zona': zona,
    'estado': estado,
    'fecha': fecha.toIso8601String(),
  };

  factory Reporte.fromMap(Map<String, Object?> map) => Reporte(
    puntoId: map['puntoId'] as int,
    nombre: map['nombre'] as String,
    zona: map['zona'] as String,
    estado: map['estado'] as String,
    fecha: DateTime.parse(map['fecha'] as String),
  );
}
