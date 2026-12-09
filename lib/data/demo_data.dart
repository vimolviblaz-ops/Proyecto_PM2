import '../models/comunidad.dart';
import '../models/punto_distribucion.dart';

const zonas = [
  'Todas las zonas',
  'Cala Cala',
  'Queru Queru',
  'Sacaba',
  'Centro',
  'Quillacollo',
];
const estados = ['Disponible', 'Poco stock', 'Agotado'];
const tipos = ['Todos', 'Garrafa GLP', 'Agua', 'Otros'];

/// Centro aproximado de cada zona de Cochabamba (para el mapa y para los
/// puntos de Comunidad que todavía no tienen coordenadas).
const centrosZona = <String, (double, double)>{
  'Cala Cala': (-17.3700, -66.1610),
  'Queru Queru': (-17.3730, -66.1440),
  'Sacaba': (-17.4030, -66.0400),
  'Centro': (-17.3935, -66.1570),
  'Quillacollo': (-17.3925, -66.2780),
};

/// Detalles que se pueden marcar en el paso 2 del reporte.
const detallesReporte = [
  'Hay fila',
  'Llegó camión',
  'Precio subió',
  'Precio normal',
  'Solo efectivo',
  'Entrega a domicilio',
  'Cambió horario',
  'Atención rápida',
];

List<PuntoDistribucion> crearDatosDemo({DateTime? ahora}) {
  final datos = [
    [
      'Distribuidora del Norte',
      'Cala Cala',
      'Garrafa GLP',
      'Disponible',
      22.5,
      '08:00 – 18:00',
      'Av. América, esq. Pando',
      '70000001',
      -17.3712,
      -66.1612,
    ],
    [
      'Agua Andina',
      'Queru Queru',
      'Agua',
      'Disponible',
      12.0,
      '07:30 – 19:00',
      'Av. Melchor Pérez, N.º 320',
      '70000002',
      -17.3748,
      -66.1452,
    ],
    [
      'Gas Express Sacaba',
      'Sacaba',
      'Garrafa GLP',
      'Poco stock',
      22.5,
      '08:00 – 17:00',
      'Av. Villazón, km 8',
      '70000003',
      -17.4029,
      -66.0408,
    ],
    [
      'Almacén La Vecina',
      'Centro',
      'Otros',
      'Disponible',
      18.0,
      '07:00 – 20:00',
      'Calle Jordán, N.º 210',
      '70000004',
      -17.3929,
      -66.1569,
    ],
    [
      'Punto GLP Central',
      'Centro',
      'Garrafa GLP',
      'Agotado',
      22.5,
      '08:00 – 18:30',
      'Av. Aroma, esq. San Martín',
      '70000005',
      -17.3958,
      -66.1528,
    ],
    [
      'Agua de mi Barrio',
      'Cala Cala',
      'Agua',
      'Poco stock',
      10.0,
      '08:00 – 18:00',
      'Calle Los Álamos, N.º 45',
      '70000006',
      -17.3681,
      -66.1651,
    ],
    [
      'Abastos del Valle',
      'Quillacollo',
      'Otros',
      'Disponible',
      24.0,
      '06:00 – 17:00',
      'Av. Blanco Galindo, km 12',
      '70000007',
      -17.3926,
      -66.2779,
    ],
    [
      'Distribuidora Las Lomas',
      'Queru Queru',
      'Garrafa GLP',
      'Disponible',
      22.5,
      '09:00 – 18:00',
      'Calle Las Lomas, N.º 105',
      '70000008',
      -17.3694,
      -66.1418,
    ],
    [
      'Garrafas El Prado',
      'Centro',
      'Garrafa GLP',
      'Poco stock',
      22.5,
      '07:00 – 19:00',
      'Av. Ballivián (El Prado), N.º 560',
      '70000009',
      -17.3868,
      -66.1585,
    ],
    [
      'Agua Pura Tunari',
      'Cala Cala',
      'Agua',
      'Disponible',
      11.0,
      '08:00 – 20:00',
      'Av. Circunvalación, N.º 1180',
      '70000010',
      -17.3655,
      -66.1580,
    ],
    [
      'Mercadito Queru Queru',
      'Queru Queru',
      'Otros',
      'Poco stock',
      20.0,
      '07:00 – 21:00',
      'Calle Tarija, N.º 742',
      '70000011',
      -17.3762,
      -66.1405,
    ],
    [
      'Distribuidora Sacaba Sur',
      'Sacaba',
      'Agua',
      'Agotado',
      10.5,
      '08:00 – 18:00',
      'Av. Chimba, N.º 95',
      '70000012',
      -17.4065,
      -66.0452,
    ],
    [
      'Tienda Doña Rosa',
      'Sacaba',
      'Otros',
      'Disponible',
      16.0,
      '06:30 – 21:00',
      'Plaza principal de Sacaba, lado norte',
      '70000013',
      -17.4012,
      -66.0381,
    ],
    [
      'GLP Quillacollo',
      'Quillacollo',
      'Garrafa GLP',
      'Disponible',
      22.5,
      '07:30 – 18:30',
      'Av. Martín Cárdenas, N.º 210',
      '70000014',
      -17.3958,
      -66.2805,
    ],
    [
      'Agua Viva Quillacollo',
      'Quillacollo',
      'Agua',
      'Poco stock',
      11.5,
      '08:00 – 19:00',
      'Calle Héroes del Chaco, N.º 33',
      '70000015',
      -17.3897,
      -66.2742,
    ],
    [
      'Minimarket 25 de Mayo',
      'Centro',
      'Otros',
      'Agotado',
      19.0,
      '08:00 – 22:00',
      'Plaza 14 de Septiembre, calle 25 de Mayo',
      '70000016',
      -17.3940,
      -66.1563,
    ],
  ];
  return datos.indexed.map((entry) {
    final (i, d) = entry;
    return PuntoDistribucion(
      id: i + 1,
      // Los primeros diez ya fueron verificados por la administración; el
      // resto espera revisión, para que el panel muestre el flujo completo.
      verificado: i < 10,
      nombre: d[0] as String,
      zona: d[1] as String,
      tipoInsumo: d[2] as String,
      estado: d[3] as String,
      precio: d[4] as double,
      horario: d[5] as String,
      direccion: d[6] as String,
      telefono: d[7] as String,
      latitud: d[8] as double,
      longitud: d[9] as double,
      inventario: Map.of(inventarioDemo[i]),
      ultimaActualizacion: (ahora ?? DateTime.now())
          .subtract(Duration(minutes: 12 + i * 9))
          .toIso8601String(),
    );
  }).toList();
}

/// Secciones de la bodega de cada punto de ejemplo (por posición).
const inventarioDemo = <Map<String, String>>[
  {'Agua': 'Poco stock'},
  {'Alimentos': 'Disponible', 'Higiene': 'Agotado'},
  {},
  {
    'Gas GLP': 'Agotado',
    'Agua': 'Disponible',
    'Higiene': 'Disponible',
    'Limpieza': 'Poco stock',
  },
  {'Agua': 'Disponible'},
  {},
  {'Gas GLP': 'Poco stock', 'Agua': 'Disponible', 'Limpieza': 'Disponible'},
  {},
  {'Agua': 'Disponible'},
  {'Higiene': 'Disponible'},
  {'Agua': 'Poco stock', 'Higiene': 'Disponible', 'Limpieza': 'Agotado'},
  {},
  {'Gas GLP': 'Disponible', 'Agua': 'Agotado', 'Higiene': 'Poco stock'},
  {},
  {'Alimentos': 'Disponible'},
  {'Agua': 'Agotado', 'Higiene': 'Poco stock', 'Limpieza': 'Disponible'},
];

/// Reseñas de ejemplo (nombres ficticios) para la primera apertura.
List<Resena> crearResenasDemo({DateTime? ahora}) {
  final base = ahora ?? DateTime.now();
  const datos = [
    (1, 'Marcela R.', 5, 'Siempre tienen garrafas y el peso es exacto.'),
    (1, 'Iván C.', 4, 'Buena atención, a veces hay fila temprano.'),
    (2, 'Lucía P.', 5, 'Agua bien sellada y entregan a domicilio.'),
    (3, 'Raúl M.', 3, 'Llegan tarde los camiones los lunes.'),
    (4, 'Sonia V.', 5, 'Tienen de todo y precios justos.'),
    (4, 'Diego A.', 4, ''),
    (5, 'Carla Q.', 2, 'Dijeron que no había y luego sí vendían.'),
    (7, 'Wilma T.', 4, 'Buen surtido de alimentos.'),
    (8, 'Jorge F.', 5, 'Rápidos y amables.'),
    (9, 'Patricia L.', 4, 'Bien ubicada en El Prado.'),
    (10, 'Ana G.', 5, 'El bidón llegó en 20 minutos.'),
    (13, 'Mario S.', 5, 'Doña Rosa siempre tiene algo para salir del apuro.'),
    (14, 'Elena B.', 3, 'A veces cierran antes de la hora.'),
    (16, 'Óscar N.', 2, 'Los precios subieron sin aviso.'),
  ];
  return [
    for (final (i, d) in datos.indexed)
      Resena(
        puntoId: d.$1,
        autor: d.$2,
        estrellas: d.$3,
        comentario: d.$4,
        fecha: base.subtract(Duration(hours: 5 + i * 7)),
      ),
  ];
}

/// Quejas de ejemplo para que el panel del administrador no empiece vacío.
List<Queja> crearQuejasDemo({DateTime? ahora}) {
  final base = ahora ?? DateTime.now();
  return [
    Queja(
      puntoId: 5,
      nombrePunto: 'Punto GLP Central',
      autor: 'Carla Q.',
      motivo: 'Información falsa en la app',
      detalle: 'Marcaban agotado pero vendían a otro precio por detrás.',
      fecha: base.subtract(const Duration(hours: 3)),
    ),
    Queja(
      puntoId: 16,
      nombrePunto: 'Minimarket 25 de Mayo',
      autor: 'Óscar N.',
      motivo: 'Precio abusivo',
      detalle: 'El aceite costaba Bs 4 más que la semana pasada.',
      fecha: base.subtract(const Duration(hours: 20)),
    ),
    Queja(
      puntoId: 14,
      nombrePunto: 'GLP Quillacollo',
      autor: 'Elena B.',
      motivo: 'Cerrado en horario de atención',
      detalle: 'Fui a las 17:30 y ya estaba cerrado.',
      fecha: base.subtract(const Duration(days: 2)),
      respuesta: 'Hablamos con el distribuidor: ajustó su horario a 07:30 – 18:30. Gracias por avisar.',
    ),
    Queja(
      puntoId: 4,
      nombrePunto: 'Almacén La Vecina',
      autor: 'Rodrigo P.',
      motivo: 'Peso o medida incompleta',
      detalle: 'El kilo de arroz pesó 900 gramos en mi balanza.',
      fecha: base.subtract(const Duration(hours: 9)),
    ),
  ];
}

/// Avisos iniciales: las quejas abiertas llegan a los administradores.
List<Notificacion> notificacionesDemo({DateTime? ahora}) => [
  for (final q in crearQuejasDemo(ahora: ahora).where((q) => !q.respondida))
    Notificacion(
      para: 'admin',
      tipo: 'queja',
      titulo: 'Nueva queja: ${q.motivo}',
      cuerpo: '${q.autor} sobre ${q.nombrePunto}: ${q.detalle}',
      fecha: q.fecha,
      puntoId: q.puntoId,
    ),
];
