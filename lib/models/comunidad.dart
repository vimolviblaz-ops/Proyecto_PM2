/// Reseña de un vecino sobre un punto: de 1 a 5 estrellas y un comentario.
class Resena {
  const Resena({
    this.id,
    required this.puntoId,
    required this.autor,
    this.autorId = 0,
    required this.estrellas,
    this.comentario = '',
    required this.fecha,
    this.respuesta = '',
    this.oculta = false,
  });
  final int? id;
  final int puntoId, autorId, estrellas;
  final String autor, comentario;
  final DateTime fecha;

  /// Respuesta pública del negocio a la reseña.
  final String respuesta;

  /// Ocultada por la administración (ofensiva o falsa): no cuenta en el
  /// promedio ni se muestra a los compradores.
  final bool oculta;

  bool get respondida => respuesta.isNotEmpty;

  Map<String, Object?> toMap() => {
    'id': id,
    'puntoId': puntoId,
    'autor': autor,
    'autorId': autorId,
    'estrellas': estrellas,
    'comentario': comentario,
    'fecha': fecha.toIso8601String(),
    'respuesta': respuesta,
    'oculta': oculta ? 1 : 0,
  };

  factory Resena.fromMap(Map<String, Object?> m) => Resena(
    id: m['id'] as int?,
    puntoId: m['puntoId'] as int,
    autor: m['autor'] as String,
    autorId: (m['autorId'] as int?) ?? 0,
    estrellas: m['estrellas'] as int,
    comentario: (m['comentario'] as String?) ?? '',
    fecha: DateTime.parse(m['fecha'] as String),
    respuesta: (m['respuesta'] as String?) ?? '',
    oculta: m['oculta'] == 1 || m['oculta'] == true,
  );
}

/// Motivos de queja que se ofrecen al vecino.
const motivosQueja = [
  'Precio abusivo',
  'Mal estado del producto',
  'Mala atención',
  'Cerrado en horario de atención',
  'Peso o medida incompleta',
  'Información falsa en la app',
  'Otro',
];

/// Queja formal sobre un punto. El administrador la responde.
class Queja {
  const Queja({
    this.id,
    required this.puntoId,
    required this.nombrePunto,
    required this.autor,
    this.autorId = 0,
    required this.motivo,
    this.detalle = '',
    required this.fecha,
    this.respuesta = '',
  });
  final int? id;
  final int puntoId, autorId;
  final String nombrePunto, autor, motivo, detalle, respuesta;
  final DateTime fecha;

  bool get respondida => respuesta.isNotEmpty;

  Map<String, Object?> toMap() => {
    'id': id,
    'puntoId': puntoId,
    'nombrePunto': nombrePunto,
    'autor': autor,
    'autorId': autorId,
    'motivo': motivo,
    'detalle': detalle,
    'fecha': fecha.toIso8601String(),
    'respuesta': respuesta,
  };

  factory Queja.fromMap(Map<String, Object?> m) => Queja(
    id: m['id'] as int?,
    puntoId: m['puntoId'] as int,
    nombrePunto: m['nombrePunto'] as String,
    autor: m['autor'] as String,
    autorId: (m['autorId'] as int?) ?? 0,
    motivo: m['motivo'] as String,
    detalle: (m['detalle'] as String?) ?? '',
    fecha: DateTime.parse(m['fecha'] as String),
    respuesta: (m['respuesta'] as String?) ?? '',
  );
}

/// Aviso para una persona, para todos los administradores o para todos.
///
/// [para]: `todos`, `admin` o `u:<id de la cuenta>`. [origenId] es quien lo
/// provocó: no se le muestra su propio aviso de zona.
class Notificacion {
  const Notificacion({
    this.id,
    required this.para,
    required this.tipo,
    required this.titulo,
    required this.cuerpo,
    required this.fecha,
    this.puntoId,
    this.origenId = 0,
    this.leida = false,
  });
  final int? id;
  final String para, tipo, titulo, cuerpo;
  final DateTime fecha;
  final int? puntoId;
  final int origenId;
  final bool leida;

  Map<String, Object?> toMap() => {
    'id': id,
    'para': para,
    'tipo': tipo,
    'titulo': titulo,
    'cuerpo': cuerpo,
    'fecha': fecha.toIso8601String(),
    'puntoId': puntoId,
    'origenId': origenId,
    'leida': leida ? 1 : 0,
  };

  factory Notificacion.fromMap(Map<String, Object?> m) => Notificacion(
    id: m['id'] as int?,
    para: m['para'] as String,
    tipo: m['tipo'] as String,
    titulo: m['titulo'] as String,
    cuerpo: m['cuerpo'] as String,
    fecha: DateTime.parse(m['fecha'] as String),
    puntoId: m['puntoId'] as int?,
    origenId: (m['origenId'] as int?) ?? 0,
    leida: (m['leida'] as int? ?? 0) == 1,
  );

  Notificacion leidaYa() => Notificacion(
    id: id,
    para: para,
    tipo: tipo,
    titulo: titulo,
    cuerpo: cuerpo,
    fecha: fecha,
    puntoId: puntoId,
    origenId: origenId,
    leida: true,
  );
}
