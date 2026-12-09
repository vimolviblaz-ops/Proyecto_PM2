import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../data/historial_demo.dart';
import '../main.dart';
import '../models/comunidad.dart';
import '../models/punto_distribucion.dart';
import '../models/reporte.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/map_view.dart';
import '../widgets/common/status_pill.dart';
import '../widgets/graficos/graficos.dart';

/// Estadísticas del panel de administración, ordenadas por lo que cada
/// gráfico responde: desviación, correlación, clasificación, distribución,
/// cambios en el tiempo, magnitud, parte de un todo y espacio.
class EstadisticasAdmin extends StatelessWidget {
  const EstadisticasAdmin({super.key});

  static const _dias = 35;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final d = _Datos(state, _dias);
    if (d.puntos.isEmpty) {
      return Text(
        'Las estadísticas aparecen cuando hay puntos en el catálogo.',
        style: context.type.secondary(14),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Seccion('Desviación', 'Cuánto se aleja cada valor de lo normal.', [
          _precioVsPromedio(context, d),
          _opinionesPorZona(context, d),
        ]),
        _Seccion('Correlación', 'Si dos cosas se mueven juntas.', [
          _precioVsCalificacion(context, d),
          _semanas(context, d),
        ]),
        _Seccion('Clasificación', 'Quién está arriba y quién abajo.', [
          _ranking(context, d),
          _frescura(context, d),
        ]),
        _Seccion('Distribución', 'Cómo se reparten los valores.', [
          _estrellas(context, d),
          _preciosPorInsumo(context, d),
        ]),
        _Seccion(
          'Cambios en el tiempo',
          'Qué pasó día a día en las últimas $_dias jornadas.',
          [_lineaDiaria(context, d), _calendario(context, d)],
        ),
        _Seccion('Magnitud', 'Tamaños comparados.', [
          _reportesPorZona(context, d),
          _marimekko(context, d),
        ]),
        _Seccion('Parte de un todo', 'Cómo se divide el total.', [
          _anillo(context, d),
          _venn(context, d),
        ]),
        _Seccion('Espacial', 'Dónde ocurre en Cochabamba.', [
          _mapa(context, d),
        ], ancho: true),
      ],
    );
  }

  // ------------------------------------------------------------ desviación

  Widget _precioVsPromedio(BuildContext context, _Datos d) {
    final p = context.palette;
    final media = <String, double>{};
    for (final tipo in tipos.skip(1)) {
      final l = d.puntos
          .where((x) => x.tipoInsumo == tipo)
          .map((x) => x.precio);
      if (l.isNotEmpty) media[tipo] = l.reduce((a, b) => a + b) / l.length;
    }
    final filas = [
      for (final x in d.puntos)
        (x.nombre, x.precio - (media[x.tipoInsumo] ?? x.precio), x.tipoInsumo),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return _Ficha(
      titulo: 'Precio frente al promedio de su insumo',
      explica: 'Bolivianos por encima (más caro) o por debajo (más barato) del precio medio de su mismo tipo de insumo. La garrafa tiene precio fijo, por eso queda en cero.',
      leyenda: Leyenda([
        (p.accentStrong, 'Más caro que el promedio'),
        (colorFrio(context), 'Más barato'),
      ]),
      child: Grafico(
        alto: 22.0 * filas.length,
        descripcion:
            'Diferencia de precio de cada punto con el promedio de su insumo',
        pintor: (e) => PintorDivergente(
          e,
          filas: [for (final f in filas) (f.$1, f.$2)],
          positivo: p.accentStrong,
          negativo: colorFrio(context),
          unidad: ' Bs',
          globo: (n, v) {
            final f = filas.firstWhere((x) => x.$1 == n);
            return '$n (${f.$3}): ${v >= 0 ? 'Bs ${v.toStringAsFixed(2)} más caro' : 'Bs ${(-v).toStringAsFixed(2)} más barato'} que el promedio de Bs ${media[f.$3]!.toStringAsFixed(2)}';
          },
        ),
      ),
    );
  }

  Widget _opinionesPorZona(BuildContext context, _Datos d) {
    final p = context.palette;
    final filas = [
      for (final z in d.zonas)
        (
          z,
          d.resenas
              .where((r) => d.zonaDe(r.puntoId) == z && r.estrellas <= 3)
              .length,
          d.resenas
              .where((r) => d.zonaDe(r.puntoId) == z && r.estrellas >= 4)
              .length,
        ),
    ];
    return _Ficha(
      titulo: 'Opiniones buenas y malas por zona',
      explica: 'Cada fila divide las reseñas de la zona en dos: a la izquierda las de 1 a 3 estrellas, a la derecha las de 4 y 5.',
      leyenda: Leyenda([
        (p.accentStrong, '1 a 3 estrellas'),
        (colorFrio(context), '4 y 5 estrellas'),
      ]),
      child: Grafico(
        alto: 34.0 * filas.length,
        descripcion: 'Reseñas negativas y positivas por zona',
        pintor: (e) => PintorColumnaDividida(
          e,
          filas: filas,
          izquierda: p.accentStrong,
          derecha: colorFrio(context),
          nombreIzq: 'de 1 a 3 ★',
          nombreDer: 'de 4 y 5 ★',
        ),
      ),
    );
  }

  // ----------------------------------------------------------- correlación

  Widget _precioVsCalificacion(BuildContext context, _Datos d) {
    final puntos = [
      for (final x in d.puntos)
        if (d.promedio(x.id!) != null)
          PuntoXY(
            x.precio,
            d.promedio(x.id!)!,
            colorInsumo(context, x.tipoInsumo),
            '${x.nombre}: Bs ${x.precio.toStringAsFixed(2)} · ${d.promedio(x.id!)!.toStringAsFixed(1)} ★ (${d.resenasDe(x.id!).length} reseñas)',
            peso: d.resenasDe(x.id!).length.toDouble(),
          ),
    ];
    final precios = d.puntos.map((x) => x.precio);
    final lo = (precios.reduce(math.min) / 4).floor() * 4.0;
    final hi = (precios.reduce(math.max) / 4).ceil() * 4.0;
    return _Ficha(
      titulo: '¿Lo más caro está mejor calificado?',
      explica: 'Cada círculo es un punto con reseñas: precio a lo ancho y calificación media a lo alto. El tamaño indica cuántas reseñas tiene.',
      leyenda: _leyendaInsumos(context),
      child: Grafico(
        alto: 240,
        descripcion: 'Dispersión de precio contra calificación',
        pintor: (e) => PintorDispersion(
          e,
          puntos: puntos,
          ejeX: 'Precio (Bs)',
          ejeY: 'Estrellas',
          rangoX: (lo, hi),
          rangoY: (1, 5),
          pasoX: 4,
        ),
      ),
    );
  }

  Widget _semanas(BuildContext context, _Datos d) {
    final p = context.palette;
    final hoy = DateUtils.dateOnly(DateTime.now());
    final etiquetas = <String>[], columnas = <int>[], linea = <double>[];
    for (var w = 4; w >= 0; w--) {
      final fin = hoy.subtract(Duration(days: 7 * w - 1));
      final inicio = fin.subtract(const Duration(days: 7));
      final l = d.reportes.where(
        (r) => !r.fecha.isBefore(inicio) && r.fecha.isBefore(fin),
      );
      etiquetas.add(w == 0 ? 'esta' : 'del ${inicio.day}/${inicio.month}');
      columnas.add(l.length);
      linea.add(
        l.isEmpty
            ? 0
            : 100 * l.where((r) => r.estado == 'Agotado').length / l.length,
      );
    }
    return _Ficha(
      titulo: 'Más reportes, ¿más desabastecimiento?',
      explica: 'Abajo, cuántos reportes llegaron cada semana; arriba, qué parte de ellos avisó «agotado».',
      leyenda: Leyenda([
        (p.accent.withValues(alpha: .55), 'Reportes por semana'),
        (p.accentStrong, '% que dicen «agotado»'),
      ]),
      nota: d.notaEjemplo,
      child: Grafico(
        alto: 240,
        descripcion: 'Reportes por semana y porcentaje de agotados',
        pintor: (e) => PintorColumnasYLinea(
          e,
          etiquetas: etiquetas,
          columnas: columnas,
          linea: linea,
          colorColumna: p.accent.withValues(alpha: .55),
          colorLinea: p.accentStrong,
          nombreColumnas: 'reportes',
          nombreLinea: 'agotado',
        ),
      ),
    );
  }

  // --------------------------------------------------------- clasificación

  Widget _ranking(BuildContext context, _Datos d) {
    final t = context.type;
    final p = context.palette;
    final lista = [
      for (final x in d.puntos)
        if (d.promedio(x.id!) != null) (x, d.promedio(x.id!)!),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return _Ficha(
      titulo: 'Puntos mejor calificados',
      explica: 'Calificación media de los vecinos, de mayor a menor.',
      child: Column(
        children: [
          for (final (i, f) in lista.take(8).indexed)
            Tooltip(
              message:
                  '${f.$1.nombre}: ${f.$2.toStringAsFixed(2)} ★ con ${d.resenasDe(f.$1.id!).length} reseñas',
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text('${i + 1}', style: t.mono(12, 600)),
                    ),
                    SizedBox(
                      width: 140,
                      child: Text(
                        f.$1.nombre,
                        style: t.body(12.5, 600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, c) => Align(
                          alignment: Alignment.centerLeft,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: f.$2 / 5),
                            duration: motion(context, AppMotion.slow),
                            curve: Curves.easeOutCubic,
                            builder: (_, v, _) => Container(
                              width: c.maxWidth * v,
                              height: 14,
                              decoration: BoxDecoration(
                                color: i == 0
                                    ? p.accent
                                    : p.accent.withValues(alpha: .55),
                                borderRadius: const BorderRadius.horizontal(
                                  right: Radius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(f.$2.toStringAsFixed(1), style: t.mono(12, 600)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _frescura(BuildContext context, _Datos d) {
    final p = context.palette;
    final ahora = DateTime.now();
    double horas(PuntoDistribucion x) =>
        ahora.difference(x.fechaActualizacion ?? ahora).inMinutes / 60;
    final maximo = math.max(
      6.0,
      (d.puntos.map(horas).reduce(math.max) / 6).ceil() * 6.0,
    );
    final filas = [
      for (final z in d.zonas)
        (
          z,
          [
            for (final x in d.puntos.where((x) => x.zona == z))
              (
                horas(x),
                p.estado(x.estado),
                '${x.nombre}: ${etiquetaEstado(x.estado)}, actualizado ${haceCuanto(x.fechaActualizacion)}',
              ),
          ],
        ),
    ];
    return _Ficha(
      titulo: '¿Qué tan al día está cada zona?',
      explica: 'Cada punto es una tienda: cuanto más a la derecha, más horas sin que nadie actualice su estado.',
      leyenda: Leyenda([
        for (final e in estados) (p.estado(e), etiquetaEstado(e)),
      ], circulo: true),
      child: Grafico(
        alto: 40.0 * filas.length + 22,
        descripcion:
            'Horas desde la última actualización de cada punto por zona',
        pintor: (e) => PintorTira(e, filas: filas, maximo: maximo, unidad: 'h'),
      ),
    );
  }

  // ---------------------------------------------------------- distribución

  Widget _estrellas(BuildContext context, _Datos d) {
    final barras = [
      for (var s = 1; s <= 5; s++)
        ('$s ★', d.resenas.where((r) => r.estrellas == s).length),
    ];
    final total = d.resenas.length;
    return _Ficha(
      titulo: 'Cómo califican los vecinos',
      explica:
          'Cuántas reseñas hay de cada cantidad de estrellas ($total en total).',
      child: Grafico(
        alto: 200,
        descripcion: 'Histograma de estrellas',
        pintor: (e) => PintorColumnas(
          e,
          barras: barras,
          color: (i) => secuencial(context, .35 + .65 * i / 4),
          globo: (n, v) =>
              '$n: $v reseñas (${total == 0 ? 0 : (100 * v / total).round()} %)',
        ),
      ),
    );
  }

  Widget _preciosPorInsumo(BuildContext context, _Datos d) {
    final grupos = [
      for (final tipo in tipos.skip(1))
        (
          tipo == 'Otros' ? 'Alimentos y otros' : tipo,
          colorInsumo(context, tipo),
          [
            for (final x in d.puntos.where((x) => x.tipoInsumo == tipo))
              x.precio,
          ],
        ),
    ];
    return _Ficha(
      titulo: 'Rango de precios por insumo',
      explica: 'La caja va del 25 % al 75 % de los precios, la raya es la mediana y los bigotes el mínimo y el máximo. Cada punto de abajo es una tienda.',
      child: Grafico(
        alto: 200,
        descripcion: 'Diagrama de cajas de precios por insumo',
        pintor: (e) => PintorCajas(e, grupos: grupos, unidad: 'Bs'),
      ),
    );
  }

  // ------------------------------------------------- cambios en el tiempo

  Widget _lineaDiaria(BuildContext context, _Datos d) {
    final p = context.palette;
    return _Ficha(
      titulo: 'Reportes de vecinos por día',
      explica: 'Total diario de reportes de estado en toda la ciudad. El último día cuenta hasta este momento.',
      nota: d.notaEjemplo,
      child: Grafico(
        alto: 200,
        descripcion: 'Línea de reportes por día',
        pintor: (e) => PintorLinea(
          e,
          dias: d.dias,
          valores: d.porDia,
          color: p.accent,
          nombre: 'reportes',
        ),
      ),
    );
  }

  Widget _calendario(BuildContext context, _Datos d) {
    final agotados = [
      for (final dia in d.dias)
        d.reportes
            .where(
              (r) => DateUtils.isSameDay(r.fecha, dia) && r.estado == 'Agotado',
            )
            .length,
    ];
    final maximo = math.max(1, agotados.reduce(math.max));
    return _Ficha(
      titulo: 'Calendario de avisos de «agotado»',
      explica: 'Cada cuadro es un día; más oscuro, más avisos de que algo se acabó. Así se ven los días de la semana más críticos.',
      leyenda: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('0', style: context.type.secondary(12)),
          const SizedBox(width: 6),
          for (var i = 0; i <= 4; i++)
            Container(
              width: 18,
              height: 10,
              margin: const EdgeInsets.only(right: 2),
              decoration: BoxDecoration(
                color: i == 0
                    ? context.palette.surfaceMuted
                    : secuencial(context, i / 4),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          const SizedBox(width: 6),
          Text('$maximo avisos', style: context.type.secondary(12)),
        ],
      ),
      nota: d.notaEjemplo,
      child: Grafico(
        alto: 250,
        descripcion: 'Mapa de calor calendario de agotados',
        pintor: (e) => PintorCalendario(
          e,
          dias: d.dias,
          valores: agotados,
          color: (t) => secuencial(context, .15 + .85 * t),
          nombre: 'avisos de agotado',
        ),
      ),
    );
  }

  // ------------------------------------------------------------- magnitud

  Widget _reportesPorZona(BuildContext context, _Datos d) {
    final barras = [
      for (final z in d.zonas) (z, d.reportes.where((r) => r.zona == z).length),
    ];
    return _Ficha(
      titulo: 'Reportes recibidos por zona',
      explica:
          'Total de reportes de las últimas ${EstadisticasAdmin._dias} jornadas en cada zona.',
      nota: d.notaEjemplo,
      child: Grafico(
        alto: 200,
        descripcion: 'Columnas de reportes por zona',
        pintor: (e) => PintorColumnas(
          e,
          barras: barras,
          color: (_) => colorFrio(context),
          globo: (n, v) => '$n: $v reportes',
          resaltar: null,
        ),
      ),
    );
  }

  Widget _marimekko(BuildContext context, _Datos d) {
    final p = context.palette;
    return _Ficha(
      titulo: 'Tamaño y estado de cada zona',
      explica: 'El ancho de cada columna es cuántos puntos tiene la zona; el alto de cada color, qué parte de ellos está disponible, con pocos insumos o agotada.',
      leyenda: Leyenda([
        for (final e in estados) (p.estado(e), etiquetaEstado(e)),
      ]),
      child: Grafico(
        alto: 220,
        descripcion: 'Marimekko de zonas por estado',
        pintor: (e) => PintorMarimekko(
          e,
          columnas: [
            for (final z in d.zonas)
              (
                z,
                [
                  for (final est in estados)
                    d.puntos
                        .where((x) => x.zona == z && x.estado == est)
                        .length,
                ],
              ),
          ],
          capas: [for (final e in estados) etiquetaEstado(e)],
          colores: [for (final e in estados) p.estado(e)],
        ),
      ),
    );
  }

  // ---------------------------------------------------- parte de un todo

  Widget _anillo(BuildContext context, _Datos d) {
    final p = context.palette;
    final partes = [
      for (final e in estados)
        (
          etiquetaEstado(e),
          d.puntos.where((x) => x.estado == e).length,
          p.estado(e),
        ),
    ];
    return _Ficha(
      titulo: 'Estado de todo el catálogo hoy',
      explica: 'Qué parte de los puntos tiene insumos ahora mismo.',
      leyenda: Leyenda([
        for (final x in partes)
          (
            x.$3,
            '${x.$1} · ${x.$2} (${(100 * x.$2 / d.puntos.length).round()} %)',
          ),
      ]),
      child: Grafico(
        alto: 210,
        descripcion: 'Anillo de estados del catálogo',
        pintor: (e) => PintorAnillo(
          e,
          partes: partes,
          centro: '${d.puntos.length}',
          subtitulo: 'puntos',
        ),
      ),
    );
  }

  Widget _venn(BuildContext context, _Datos d) {
    const nombres = ['Gas GLP', 'Agua', 'Alimentos'];
    final regiones = <int, int>{};
    for (final x in d.puntos) {
      final s = x.secciones.map((e) => e.$1).toSet();
      var mask = 0;
      for (var i = 0; i < 3; i++) {
        if (s.contains(nombres[i])) mask |= 1 << i;
      }
      if (mask != 0) regiones[mask] = (regiones[mask] ?? 0) + 1;
    }
    return _Ficha(
      titulo: 'Qué venden juntos',
      explica: 'Puntos que venden gas, agua o alimentos, y cuántos combinan dos o los tres.',
      child: Grafico(
        alto: 280,
        descripcion: 'Diagrama de Venn de secciones vendidas',
        pintor: (e) => PintorVenn(
          e,
          nombres: nombres,
          colores: [
            colorInsumo(context, 'Garrafa GLP'),
            colorInsumo(context, 'Agua'),
            colorInsumo(context, 'Otros'),
          ],
          regiones: regiones,
        ),
      ),
    );
  }

  // --------------------------------------------------------------- espacial

  Widget _mapa(BuildContext context, _Datos d) {
    final t = context.type;
    final p = context.palette;
    final indice = <String, (double, int)>{};
    for (final z in d.zonas) {
      final l = d.reportes.where((r) => r.zona == z);
      indice[z] = (
        l.isEmpty
            ? 0
            : 100 * l.where((r) => r.estado == 'Agotado').length / l.length,
        l.length,
      );
    }
    final maximo = indice.values.fold<double>(1, (m, v) => math.max(m, v.$1));
    return _Ficha(
      titulo: 'Mapa coroplético: dónde se acaba más',
      explica: 'Cada zona se pinta según qué parte de sus reportes dijo «agotado»: más oscuro, más desabastecida. Los límites de las zonas son aproximados.',
      leyenda: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('0 %', style: t.secondary(12)),
          const SizedBox(width: 6),
          for (var i = 0; i <= 4; i++)
            Container(
              width: 22,
              height: 10,
              margin: const EdgeInsets.only(right: 2),
              decoration: BoxDecoration(
                color: secuencial(context, i / 4),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          const SizedBox(width: 6),
          Text('${maximo.round()} %', style: t.secondary(12)),
        ],
      ),
      nota: d.notaEjemplo,
      child: SizedBox(
        height: 340,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: FlutterMap(
            options: const MapOptions(
              initialCenter: LatLng(-17.388, -66.16),
              initialZoom: 11.3,
              interactionOptions: InteractionOptions(
                flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
              ),
            ),
            children: [
              capaTeselas(context),
              PolygonLayer(
                polygons: [
                  for (final z in d.zonas)
                    if (centrosZona[z] != null)
                      Polygon(
                        points: _contorno(z),
                        color: secuencial(
                          context,
                          indice[z]!.$1 / maximo,
                        ).withValues(alpha: .72),
                        borderColor: p.surface,
                        borderStrokeWidth: 2,
                      ),
                ],
              ),
              MarkerLayer(
                markers: [
                  for (final z in d.zonas)
                    if (centrosZona[z] != null)
                      Marker(
                        point: _rotulo(z),
                        width: 124,
                        height: 50,
                        child: Tooltip(
                          message:
                              '$z: ${indice[z]!.$1.round()} % de ${indice[z]!.$2} reportes dijeron «agotado»',
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: p.surface.withValues(alpha: .92),
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: p.cardShadow,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    z,
                                    style: t.body(11.5, 700),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${indice[z]!.$1.round()} % agotado',
                                    style: t.mono(10.5, 600),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                ],
              ),
              const OsmAttribution(),
            ],
          ),
        ),
      ),
    );
  }

  /// Dónde va el rótulo de cada zona: las tres zonas centrales están muy
  /// juntas, así que su rótulo se aparta un poco para no encimarse.
  static LatLng _rotulo(String zona) {
    final c = centrosZona[zona]!;
    final (dLat, dLon) = switch (zona) {
      'Cala Cala' => (.022, -.03),
      'Queru Queru' => (.022, .03),
      'Centro' => (-.022, 0.0),
      _ => (0.0, 0.0),
    };
    return LatLng(c.$1 + dLat, c.$2 + dLon);
  }

  /// Contorno aproximado de una zona: un polígono irregular alrededor de su
  /// centro (las zonas periféricas son más grandes).
  static List<LatLng> _contorno(String zona) {
    final c = centrosZona[zona]!;
    final radio = switch (zona) {
      'Sacaba' || 'Quillacollo' => .028,
      _ => .0085,
    };
    final r = math.Random(zona.hashCode);
    return [
      for (var i = 0; i < 9; i++)
        LatLng(
          c.$1 +
              math.sin(2 * math.pi * i / 9) *
                  radio *
                  (.8 + .35 * r.nextDouble()),
          c.$2 +
              math.cos(2 * math.pi * i / 9) *
                  radio *
                  1.15 *
                  (.8 + .35 * r.nextDouble()),
        ),
    ];
  }

  Widget _leyendaInsumos(BuildContext context) => Leyenda([
    (colorInsumo(context, 'Garrafa GLP'), 'Garrafa GLP'),
    (colorInsumo(context, 'Agua'), 'Agua'),
    (colorInsumo(context, 'Otros'), 'Alimentos y otros'),
  ], circulo: true);
}

/// Datos ya agrupados que usan todos los gráficos.
class _Datos {
  _Datos(AppState state, int nDias)
    : puntos = state.puntos,
      resenas = state.resenas.where((r) => !r.oculta).toList(),
      reportes = [
        ...state.reportes,
        ...historialDemo(state.puntos, dias: nDias),
      ] {
    final hoy = DateUtils.dateOnly(DateTime.now());
    dias = [
      for (var k = nDias - 1; k >= 0; k--) hoy.subtract(Duration(days: k)),
    ];
    porDia = [
      for (final dia in dias)
        reportes.where((r) => DateUtils.isSameDay(r.fecha, dia)).length,
    ];
    for (final x in puntos) {
      _zona[x.id] = x.zona;
    }
  }
  final List<PuntoDistribucion> puntos;
  final List<Resena> resenas;
  final List<Reporte> reportes;
  late final List<DateTime> dias;
  late final List<int> porDia;
  final _zona = <int?, String>{};

  List<String> get zonas => zonasCatalogo;

  String? zonaDe(int id) => _zona[id];

  List<Resena> resenasDe(int id) =>
      resenas.where((r) => r.puntoId == id).toList();

  double? promedio(int id) {
    final l = resenasDe(id);
    if (l.isEmpty) return null;
    return l.fold<int>(0, (s, r) => s + r.estrellas) / l.length;
  }

  String get notaEjemplo =>
      'Incluye un historial de ejemplo de 5 semanas para la demostración, más los reportes reales.';
}

/// Zonas del catálogo, sin «Todas las zonas».
final zonasCatalogo = zonas.skip(1).toList();

class _Seccion extends StatelessWidget {
  const _Seccion(this.titulo, this.explica, this.fichas, {this.ancho = false});
  final String titulo, explica;
  final List<Widget> fichas;
  final bool ancho;
  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(titulo, style: t.display(22)),
          const SizedBox(height: 2),
          Text(explica, style: t.secondary(13)),
          Container(
            height: 2,
            margin: const EdgeInsets.only(top: 6, bottom: Space.m),
            color: p.accent.withValues(alpha: .5),
          ),
          LayoutBuilder(
            builder: (context, c) {
              final dos = !ancho && c.maxWidth >= 760;
              if (!dos) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, f) in fichas.indexed) ...[
                      if (i > 0) const SizedBox(height: Space.l),
                      f,
                    ],
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, f) in fichas.indexed) ...[
                    if (i > 0) const SizedBox(width: Space.l),
                    Expanded(child: f),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Ficha extends StatelessWidget {
  const _Ficha({
    required this.titulo,
    required this.explica,
    required this.child,
    this.leyenda,
    this.nota,
  });
  final String titulo, explica;
  final Widget child;
  final Widget? leyenda;
  final String? nota;
  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return SurfaceCard(
      padding: const EdgeInsets.all(Space.l + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(titulo, style: t.body(16, 700)),
          const SizedBox(height: 4),
          Text(explica, style: t.secondary(12.5)),
          if (leyenda != null) ...[const SizedBox(height: 10), leyenda!],
          const SizedBox(height: 14),
          child,
          if (nota != null) ...[
            const SizedBox(height: 10),
            Text(
              nota!,
              style: t.secondary(11).copyWith(fontStyle: FontStyle.italic),
            ),
          ],
        ],
      ),
    );
  }
}
