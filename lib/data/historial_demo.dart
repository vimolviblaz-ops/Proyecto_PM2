import 'dart:math';

import '../models/punto_distribucion.dart';
import '../models/reporte.dart';

/// Historial de reportes de ejemplo (5 semanas) para que las estadísticas
/// del panel tengan forma en la demostración. Es determinista: siempre da
/// lo mismo para el mismo catálogo y día. El panel lo rotula como «datos de
/// ejemplo» en cada gráfico que lo usa.
List<Reporte> historialDemo(
  List<PuntoDistribucion> puntos, {
  DateTime? ahora,
  int dias = 35,
}) {
  final hoy = ahora ?? DateTime.now();
  const autores = [
    'Marcela R.',
    'Iván C.',
    'Lucía P.',
    'Raúl M.',
    'Sonia V.',
    'Diego A.',
    'Carla Q.',
    'Wilma T.',
    'Jorge F.',
    'Ana G.',
  ];
  final lista = <Reporte>[];
  for (final p in puntos) {
    final r = Random(7919 * (p.id ?? p.nombre.hashCode) + dias);
    // Cuanto peor el estado actual, más agotados en su historia.
    final pAgotado = switch (p.estado) {
      'Agotado' => .45,
      'Poco stock' => .22,
      _ => .08,
    };
    final pPoco = switch (p.estado) {
      'Agotado' => .3,
      'Poco stock' => .45,
      _ => .2,
    };
    for (var d = dias - 1; d >= 0; d--) {
      final dia = DateTime(hoy.year, hoy.month, hoy.day - d);
      // Más movimiento los lunes (llegan camiones) y sábados (compras).
      final extra =
          dia.weekday == DateTime.monday || dia.weekday == DateTime.saturday
          ? .25
          : 0.0;
      // La demanda sube en las últimas semanas (frío de junio a agosto).
      final tendencia = .25 * (1 - d / dias);
      final n = r.nextDouble() < .28 + extra + tendencia ? 1 + r.nextInt(2) : 0;
      for (var k = 0; k < n; k++) {
        final x = r.nextDouble();
        final estado = x < pAgotado
            ? 'Agotado'
            : x < pAgotado + pPoco
            ? 'Poco stock'
            : 'Disponible';
        final hora = dia.add(
          Duration(hours: 7 + r.nextInt(13), minutes: r.nextInt(60)),
        );
        if (hora.isAfter(hoy)) continue;
        lista.add(
          Reporte(
            puntoId: p.id ?? 0,
            nombre: p.nombre,
            zona: p.zona,
            estado: estado,
            fecha: hora,
            autor: autores[r.nextInt(autores.length)],
          ),
        );
      }
    }
  }
  lista.sort((a, b) => b.fecha.compareTo(a.fecha));
  return lista;
}
