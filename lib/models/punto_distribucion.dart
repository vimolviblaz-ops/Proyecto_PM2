// Modelo de datos de AbastoZona.
// Autoría original: Alaitz Keyra Felipez Ledezma (Tarea 1).
// Entrega final: se añaden coordenadas para el mapa y utilidades de tiempo.

/// Punto de venta o repartidor de gas GLP, agua u otros insumos básicos.
class PuntoDistribucion {
  int? id;
  int? propietarioId;

  /// true cuando la administración comprobó que el negocio es real.
  bool verificado;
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

  /// Estado de cada sección de la bodega ("Agua" → "Poco stock"). Las
  /// secciones que no aparecen no se venden en el punto.
  Map<String, String> inventario;

  PuntoDistribucion({
    this.id,
    this.propietarioId,
    this.verificado = false,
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
    Map<String, String>? inventario,
  }) : inventario = inventario ?? {};

  /// Sección principal según el insumo del punto.
  String get seccionPrincipal => switch (tipoInsumo) {
    'Garrafa GLP' => 'Gas GLP',
    'Agua' => 'Agua',
    _ => 'Alimentos',
  };

  /// Secciones en el orden de la bodega. La principal siempre refleja el
  /// último estado reportado del punto.
  List<(String, String)> get secciones {
    final mapa = {...inventario, seccionPrincipal: estado};
    return [
      for (final s in seccionesBodega)
        if (mapa[s] != null) (s, mapa[s]!),
    ];
  }

  static String inventarioATexto(Map<String, String> m) =>
      m.entries.map((e) => '${e.key}=${e.value}').join('|');

  static Map<String, String> inventarioDesdeTexto(Object? v) {
    if (v is Map) return v.map((k, v) => MapEntry('$k', '$v'));
    if (v is! String || v.isEmpty) return {};
    return {
      for (final par in v.split('|'))
        if (par.contains('=')) par.split('=').first: par.split('=').last,
    };
  }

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
      'inventario': inventarioATexto(inventario),
    };
  }

  /// Para leer desde SQLite o desde la API.
  factory PuntoDistribucion.fromMap(Map<String, dynamic> map) {
    return PuntoDistribucion(
      id: map['id'] as int?,
      propietarioId: map['propietarioId'] as int?,
      verificado: map['verificado'] == 1 || map['verificado'] == true,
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
      inventario: inventarioDesdeTexto(map['inventario']),
    );
  }

  /// Copia independiente. Dueño y verificación no viajan en [toMap]: los
  /// cambian solo la administración y el registro de la tienda.
  PuntoDistribucion copia() => PuntoDistribucion.fromMap(toMap())
    ..propietarioId = propietarioId
    ..verificado = verificado;

  DateTime? get fechaActualizacion => DateTime.tryParse(ultimaActualizacion);

  bool get tieneUbicacion => latitud != null && longitud != null;
}

/// Secciones de la mini bodega, en el orden de los estantes.
const seccionesBodega = ['Gas GLP', 'Agua', 'Alimentos', 'Higiene', 'Limpieza'];

/// Texto relativo corto: "hace 12 min", "hace 3 h", "hace 2 d".
String haceCuanto(DateTime? fecha, {DateTime? ahora}) {
  if (fecha == null) return 'sin fecha';
  final diff = (ahora ?? DateTime.now()).difference(fecha);
  if (diff.inMinutes < 1) return 'hace instantes';
  if (diff.inMinutes < 60) return 'hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'hace ${diff.inHours} h';
  return 'hace ${diff.inDays} d';
}
