/// Reporte de disponibilidad hecho por un vecino sobre un punto.
class Reporte {
  const Reporte({
    required this.puntoId,
    required this.nombre,
    required this.zona,
    required this.estado,
    required this.fecha,
    this.comentario = '',
    this.detalles = const [],
    this.autor = '',
    this.foto = '',
  });
  final int puntoId;
  final String nombre, zona, estado;
  final DateTime fecha;

  /// Comentario libre (opcional) del paso 3 del reporte.
  final String comentario;

  /// Detalles marcados en el paso 2 ("Hay fila", "Llegó camión"...).
  final List<String> detalles;
  final String autor;

  /// URL de la foto de evidencia en Cloudinary (vacía si no hay foto).
  final String foto;

  Map<String, Object> toMap() => {
    'puntoId': puntoId,
    'nombre': nombre,
    'zona': zona,
    'estado': estado,
    'fecha': fecha.toIso8601String(),
    'comentario': comentario,
    'detalles': detalles.join('|'),
    'autor': autor,
    'foto': foto,
  };

  factory Reporte.fromMap(Map<String, Object?> map) => Reporte(
    puntoId: map['puntoId'] as int,
    nombre: map['nombre'] as String,
    zona: map['zona'] as String,
    estado: map['estado'] as String,
    fecha: DateTime.parse(map['fecha'] as String),
    comentario: (map['comentario'] as String?) ?? '',
    detalles: switch (map['detalles']) {
      final String s when s.isNotEmpty => s.split('|'),
      final List<Object?> l => l.whereType<String>().toList(),
      _ => const [],
    },
    autor: (map['autor'] as String?) ?? '',
    foto: (map['foto'] as String?) ?? '',
  );
}

/// Datos extra que acompañan un reporte.
class DetalleReporte {
  const DetalleReporte({
    this.comentario = '',
    this.detalles = const [],
    this.foto = '',
  });
  final String comentario;
  final List<String> detalles;

  /// URL de la foto ya subida a Cloudinary (opcional).
  final String foto;
}
