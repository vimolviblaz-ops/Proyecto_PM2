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
    ],
  ];
  return datos.indexed.map((entry) {
    final (i, d) = entry;
    return PuntoDistribucion(
      id: i + 1,
      nombre: d[0] as String,
      zona: d[1] as String,
      tipoInsumo: d[2] as String,
      estado: d[3] as String,
      precio: d[4] as double,
      horario: d[5] as String,
      direccion: d[6] as String,
      telefono: d[7] as String,
      ultimaActualizacion: (ahora ?? DateTime.now())
          .subtract(Duration(minutes: 12 + i * 9))
          .toIso8601String(),
    );
  }).toList();
}
