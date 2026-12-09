// Gráficos del panel de administración, dibujados a mano con CustomPainter
// para que se vean iguales en web y Android, en tema claro y oscuro.
//
// Reglas que siguen todos: marcas finas con puntas redondeadas de 4 px, 2 px
// de separación entre rellenos, texto siempre en los colores de texto (nunca
// en el color de la serie), leyenda cuando hay dos series o más y un globo
// con el dato exacto al pasar el mouse o tocar.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Colores de los tres tipos de insumo (paleta validada para daltonismo).
Color colorInsumo(BuildContext context, String tipo) {
  final oscuro = context.palette.dark;
  return switch (tipo) {
    'Garrafa GLP' => oscuro ? const Color(0xFFD28E05) : const Color(0xFFF2A600),
    'Agua' => oscuro ? const Color(0xFF338CED) : const Color(0xFF257DE0),
    _ => oscuro ? const Color(0xFFE24D8B) : const Color(0xFFEE7FAC),
  };
}

/// Polo frío de las escalas divergentes (el cálido es `accentStrong`).
Color colorFrio(BuildContext context) =>
    context.palette.dark ? const Color(0xFF338CED) : const Color(0xFF257DE0);

/// Paso de una escala secuencial de un solo tono, de 0 (claro) a 1.
Color secuencial(BuildContext context, double t) {
  final p = context.palette;
  final base = p.dark ? p.surfaceMuted : const Color(0xFFF6E3DA);
  final fuerte = p.dark ? p.accent : const Color(0xFF9C3D22);
  return Color.lerp(base, fuerte, t.clamp(0, 1))!;
}

/// Estilos de texto de los gráficos.
class EstiloGrafico {
  EstiloGrafico.de(BuildContext context)
    : p = context.palette,
      etiqueta = context.type.secondary(11.5),
      valor = context.type
          .mono(11.5, 600)
          .copyWith(color: context.palette.textPrimary),
      fuerte = context.type.body(12.5, 650);
  final Palette p;
  final TextStyle etiqueta, valor, fuerte;
}

/// Base de los pintores: guarda las zonas sensibles para el globo.
abstract class Pintor extends CustomPainter {
  Pintor(this.e);
  final EstiloGrafico e;
  final zonas = <(Rect, String)>[];

  void zona(Rect r, String texto) => zonas.add((r.inflate(3), texto));

  /// Escribe [s] en [o]; [ax] y [ay] alinean (0 izquierda/arriba, .5 centro,
  /// 1 derecha/abajo). Devuelve el tamaño del texto.
  Size texto(
    Canvas c,
    String s,
    Offset o, {
    TextStyle? estilo,
    double ax = 0,
    double ay = .5,
    double? max,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: estilo ?? e.etiqueta),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: max ?? double.infinity);
    tp.paint(c, o - Offset(tp.width * ax, tp.height * ay));
    return tp.size;
  }

  Paint relleno(Color c) => Paint()..color = c;

  Paint trazo(Color c, [double w = 1]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void reglaHorizontal(Canvas c, double y, double x0, double x1) =>
      c.drawLine(Offset(x0, y), Offset(x1, y), trazo(e.p.border));

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

/// Lienzo con globo informativo al pasar el mouse o tocar.
class Grafico extends StatefulWidget {
  const Grafico({
    super.key,
    required this.alto,
    required this.pintor,
    this.descripcion = '',
  });
  final double alto;
  final Pintor Function(EstiloGrafico e) pintor;

  /// Resumen para lectores de pantalla.
  final String descripcion;
  @override
  State<Grafico> createState() => _GraficoState();
}

class _GraficoState extends State<Grafico> {
  (Offset, String)? _globo;
  Pintor? _ultimo;

  void _buscar(Offset pos) {
    final hit = _ultimo?.zonas.where((z) => z.$1.contains(pos)).lastOrNull;
    final nuevo = hit == null ? null : (pos, hit.$2);
    if (nuevo?.$2 != _globo?.$2 || nuevo?.$1 != _globo?.$1) {
      setState(() => _globo = nuevo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = EstiloGrafico.de(context);
    final p = context.palette;
    final t = context.type;
    return Semantics(
      label: widget.descripcion,
      excludeSemantics: widget.descripcion.isNotEmpty,
      child: SizedBox(
        height: widget.alto,
        child: LayoutBuilder(
          builder: (context, c) {
            final pintor = _ultimo = widget.pintor(e);
            final g = _globo;
            return MouseRegion(
              onHover: (ev) => _buscar(ev.localPosition),
              onExit: (_) => setState(() => _globo = null),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _buscar(d.localPosition),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(child: CustomPaint(painter: pintor)),
                    if (g != null)
                      Positioned(
                        left: (g.$1.dx + 12).clamp(
                          0,
                          math.max(0, c.maxWidth - 190),
                        ),
                        top: (g.$1.dy - 46).clamp(-8, widget.alto - 30),
                        child: IgnorePointer(
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 190),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: p.dark ? p.surfaceElevated : p.textPrimary,
                              borderRadius: BorderRadius.circular(8),
                              border: p.dark
                                  ? Border.all(color: p.border)
                                  : null,
                            ),
                            child: Text(
                              g.$2,
                              style: t
                                  .body(12, 600)
                                  .copyWith(
                                    color: p.dark ? p.textPrimary : p.surface,
                                  ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Leyenda: muestra de color + nombre (+ valor opcional).
class Leyenda extends StatelessWidget {
  const Leyenda(this.items, {super.key, this.circulo = false});
  final List<(Color, String)> items;
  final bool circulo;
  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        for (final it in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: it.$1,
                  shape: circulo ? BoxShape.circle : BoxShape.rectangle,
                  borderRadius: circulo ? null : BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 6),
              Text(it.$2, style: t.secondary(12)),
            ],
          ),
      ],
    );
  }
}

String _n(num v, [int dec = 0]) => v.toStringAsFixed(dec);

// ------------------------------------------------------------- desviación

/// Barras divergentes horizontales desde un eje central en cero.
class PintorDivergente extends Pintor {
  PintorDivergente(
    super.e, {
    required this.filas,
    required this.positivo,
    required this.negativo,
    required this.globo,
    this.unidad = '',
  });
  final List<(String, double)> filas;
  final Color positivo, negativo;
  final String unidad;
  final String Function(String, double) globo;

  @override
  void paint(Canvas c, Size s) {
    if (filas.isEmpty) return;
    const etiquetaAncho = 118.0, valorAncho = 44.0;
    const x0 = etiquetaAncho + valorAncho;
    final x1 = s.width - valorAncho;
    final cx = (x0 + x1) / 2;
    final maxAbs = filas.fold<double>(.01, (m, f) => math.max(m, f.$2.abs()));
    final alto = s.height / filas.length;
    final barra = math.min(14.0, alto - 4);
    for (final (i, f) in filas.indexed) {
      final y = alto * i + alto / 2;
      texto(c, f.$1, Offset(0, y), max: etiquetaAncho - 6);
      final w = (x1 - cx) * f.$2.abs() / maxAbs;
      final r = f.$2 >= 0
          ? Rect.fromLTWH(cx + 1, y - barra / 2, math.max(w, 1.5), barra)
          : Rect.fromLTWH(cx - 1 - w, y - barra / 2, math.max(w, 1.5), barra);
      c.drawRRect(
        f.$2 >= 0
            ? RRect.fromRectAndCorners(
                r,
                topRight: const Radius.circular(4),
                bottomRight: const Radius.circular(4),
              )
            : RRect.fromRectAndCorners(
                r,
                topLeft: const Radius.circular(4),
                bottomLeft: const Radius.circular(4),
              ),
        relleno(f.$2 >= 0 ? positivo : negativo),
      );
      final signo = f.$2 > 0 ? '+' : (f.$2 < 0 ? '−' : '±');
      final etiquetaValor = '$signo${_n(f.$2.abs(), 1)}$unidad';
      if (f.$2 >= 0) {
        texto(c, etiquetaValor, Offset(r.right + 5, y), estilo: e.valor);
      } else {
        texto(c, etiquetaValor, Offset(r.left - 5, y), estilo: e.valor, ax: 1);
      }
      zona(Rect.fromLTWH(0, y - alto / 2, s.width, alto), globo(f.$1, f.$2));
    }
    c.drawLine(Offset(cx, 0), Offset(cx, s.height), trazo(e.p.textSecondary));
  }
}

/// «Tabla de columna»: cada fila se divide en dos componentes que crecen
/// hacia lados opuestos de un eje (p. ej. reseñas negativas | positivas).
class PintorColumnaDividida extends Pintor {
  PintorColumnaDividida(
    super.e, {
    required this.filas,
    required this.izquierda,
    required this.derecha,
    required this.nombreIzq,
    required this.nombreDer,
  });
  final List<(String, int, int)> filas;
  final Color izquierda, derecha;
  final String nombreIzq, nombreDer;

  @override
  void paint(Canvas c, Size s) {
    if (filas.isEmpty) return;
    const etiquetaAncho = 96.0;
    final x0 = etiquetaAncho + 26, x1 = s.width - 26;
    final cx = (x0 + x1) / 2;
    final maximo = filas.fold<int>(
      1,
      (m, f) => math.max(m, math.max(f.$2, f.$3)),
    );
    final alto = s.height / filas.length;
    final barra = math.min(16.0, alto - 6);
    for (final (i, f) in filas.indexed) {
      final y = alto * i + alto / 2;
      texto(c, f.$1, Offset(0, y), max: etiquetaAncho - 6);
      final wi = (cx - x0) * f.$2 / maximo;
      final wd = (x1 - cx) * f.$3 / maximo;
      if (f.$2 > 0) {
        c.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(cx - 1 - wi, y - barra / 2, wi, barra),
            topLeft: const Radius.circular(4),
            bottomLeft: const Radius.circular(4),
          ),
          relleno(izquierda),
        );
      }
      if (f.$3 > 0) {
        c.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(cx + 1, y - barra / 2, wd, barra),
            topRight: const Radius.circular(4),
            bottomRight: const Radius.circular(4),
          ),
          relleno(derecha),
        );
      }
      texto(c, '${f.$2}', Offset(cx - wi - 5, y), estilo: e.valor, ax: 1);
      texto(c, '${f.$3}', Offset(cx + wd + 5, y), estilo: e.valor);
      zona(
        Rect.fromLTWH(0, y - alto / 2, s.width, alto),
        '${f.$1}: ${f.$3} $nombreDer, ${f.$2} $nombreIzq',
      );
    }
    c.drawLine(Offset(cx, 0), Offset(cx, s.height), trazo(e.p.textSecondary));
  }
}

// ------------------------------------------------------------ correlación

/// Punto de un diagrama de dispersión.
class PuntoXY {
  const PuntoXY(this.x, this.y, this.color, this.globo, {this.peso = 1});
  final double x, y;
  final Color color;
  final String globo;

  /// Tamaño relativo de la marca (p. ej. número de reseñas).
  final double peso;
}

class PintorDispersion extends Pintor {
  PintorDispersion(
    super.e, {
    required this.puntos,
    required this.ejeX,
    required this.ejeY,
    required this.rangoX,
    required this.rangoY,
    this.pasoX = 2,
    this.pasoY = 1,
  });
  final List<PuntoXY> puntos;
  final String ejeX, ejeY;
  final (double, double) rangoX, rangoY;
  final double pasoX, pasoY;

  @override
  void paint(Canvas c, Size s) {
    const izq = 34.0, abajo = 34.0, arriba = 30.0, der = 12.0;
    final area = Rect.fromLTRB(izq, arriba, s.width - der, s.height - abajo);
    double px(double x) =>
        area.left + area.width * (x - rangoX.$1) / (rangoX.$2 - rangoX.$1);
    double py(double y) =>
        area.bottom - area.height * (y - rangoY.$1) / (rangoY.$2 - rangoY.$1);
    for (var y = rangoY.$1; y <= rangoY.$2 + 1e-6; y += pasoY) {
      reglaHorizontal(c, py(y), area.left, area.right);
      texto(c, _n(y), Offset(area.left - 6, py(y)), ax: 1);
    }
    for (var x = rangoX.$1; x <= rangoX.$2 + 1e-6; x += pasoX) {
      texto(c, _n(x), Offset(px(x), area.bottom + 4), ax: .5, ay: 0);
    }
    texto(
      c,
      ejeX,
      Offset(area.center.dx, s.height),
      ax: .5,
      ay: 1,
      estilo: e.fuerte,
    );
    texto(c, ejeY, const Offset(0, 0), ay: 0, estilo: e.fuerte);
    final maxPeso = puntos.fold<double>(1, (m, p) => math.max(m, p.peso));
    for (final pt in puntos) {
      final o = Offset(px(pt.x), py(pt.y));
      final r = 5 + 5 * math.sqrt(pt.peso / maxPeso);
      c.drawCircle(o, r + 2, relleno(e.p.surface));
      c.drawCircle(o, r, relleno(pt.color.withValues(alpha: .85)));
      zona(Rect.fromCircle(center: o, radius: r + 4), pt.globo);
    }
  }
}

/// Columnas en una banda y una línea en otra, con el mismo eje de tiempo
/// (dos escalas distintas nunca comparten un mismo eje vertical).
class PintorColumnasYLinea extends Pintor {
  PintorColumnasYLinea(
    super.e, {
    required this.etiquetas,
    required this.columnas,
    required this.linea,
    required this.colorColumna,
    required this.colorLinea,
    required this.nombreColumnas,
    required this.nombreLinea,
  });
  final List<String> etiquetas;
  final List<int> columnas;

  /// Porcentajes de 0 a 100.
  final List<double> linea;
  final Color colorColumna, colorLinea;
  final String nombreColumnas, nombreLinea;

  @override
  void paint(Canvas c, Size s) {
    final n = columnas.length;
    if (n == 0) return;
    const izq = 34.0, abajo = 20.0;
    final ancho = (s.width - izq) / n;
    final hLinea = (s.height - abajo) * .40;
    final topCol = hLinea + 30;
    final baseCol = s.height - abajo;
    // Banda superior: línea 0–100 %.
    final lMax = math.max(
      10.0,
      (linea.fold<double>(0, math.max) / 10).ceil() * 10.0,
    );
    double ly(double v) => hLinea - (hLinea - 14) * v / lMax;
    reglaHorizontal(c, ly(0), izq, s.width);
    reglaHorizontal(c, ly(lMax), izq, s.width);
    texto(c, '${_n(lMax)} %', Offset(izq - 6, ly(lMax)), ax: 1);
    texto(c, '0 %', Offset(izq - 6, ly(0)), ax: 1);
    final camino = Path();
    for (var i = 0; i < n; i++) {
      final o = Offset(izq + ancho * (i + .5), ly(linea[i]));
      i == 0 ? camino.moveTo(o.dx, o.dy) : camino.lineTo(o.dx, o.dy);
    }
    c.drawPath(camino, trazo(colorLinea, 2));
    for (var i = 0; i < n; i++) {
      final o = Offset(izq + ancho * (i + .5), ly(linea[i]));
      c.drawCircle(o, 5, relleno(e.p.surface));
      c.drawCircle(o, 4, relleno(colorLinea));
    }
    texto(
      c,
      '${_n(linea.last)} %',
      Offset(izq + ancho * (n - .5), ly(linea.last) - 10),
      ax: .5,
      ay: 1,
      estilo: e.valor,
    );
    // Banda inferior: columnas.
    final cMax = columnas.fold<int>(1, math.max);
    reglaHorizontal(c, baseCol, izq, s.width);
    texto(c, '$cMax', Offset(izq - 6, topCol), ax: 1);
    texto(c, '0', Offset(izq - 6, baseCol), ax: 1);
    for (var i = 0; i < n; i++) {
      final h = (baseCol - topCol) * columnas[i] / cMax;
      final r = Rect.fromLTWH(
        izq + ancho * i + 1 + ancho * .15,
        baseCol - h,
        ancho * .7 - 2,
        h,
      );
      c.drawRRect(
        RRect.fromRectAndCorners(
          r,
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        ),
        relleno(colorColumna),
      );
      texto(
        c,
        etiquetas[i],
        Offset(izq + ancho * (i + .5), s.height),
        ax: .5,
        ay: 1,
      );
      zona(
        Rect.fromLTWH(izq + ancho * i, 0, ancho, s.height),
        '${etiquetas[i]}: ${columnas[i]} $nombreColumnas · ${_n(linea[i])} % $nombreLinea',
      );
    }
  }
}

// ----------------------------------------------------------- distribución

/// Columnas verticales con su etiqueta (histograma o magnitudes).
class PintorColumnas extends Pintor {
  PintorColumnas(
    super.e, {
    required this.barras,
    required this.color,
    required this.globo,
    this.resaltar,
  });
  final List<(String, num)> barras;
  final Color Function(int i) color;
  final String Function(String, num) globo;

  /// Índice cuyo valor se escribe siempre (además del máximo).
  final int? resaltar;

  @override
  void paint(Canvas c, Size s) {
    if (barras.isEmpty) return;
    const abajo = 22.0, arriba = 18.0;
    final maximo = barras.fold<num>(1, (m, b) => math.max(m, b.$2));
    final ancho = s.width / barras.length;
    final base = s.height - abajo;
    for (final (i, b) in barras.indexed) {
      final h = (base - arriba) * b.$2 / maximo;
      final r = Rect.fromLTWH(ancho * i + 1, base - h, ancho - 2, h);
      c.drawRRect(
        RRect.fromRectAndCorners(
          r,
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        ),
        relleno(color(i)),
      );
      if (b.$2 == maximo || i == resaltar) {
        texto(
          c,
          b.$2 == b.$2.roundToDouble() ? _n(b.$2) : _n(b.$2, 1),
          Offset(r.center.dx, r.top - 3),
          ax: .5,
          ay: 1,
          estilo: e.valor,
        );
      }
      texto(
        c,
        b.$1,
        Offset(r.center.dx, s.height),
        ax: .5,
        ay: 1,
        max: ancho - 2,
      );
      zona(Rect.fromLTWH(ancho * i, 0, ancho, s.height), globo(b.$1, b.$2));
    }
    reglaHorizontal(c, base, 0, s.width);
  }
}

/// Caja y bigotes por grupo, con cada observación como punto.
class PintorCajas extends Pintor {
  PintorCajas(super.e, {required this.grupos, required this.unidad});

  /// Nombre, color y valores de cada grupo.
  final List<(String, Color, List<double>)> grupos;
  final String unidad;

  static double _cuantil(List<double> v, double q) {
    final pos = (v.length - 1) * q;
    final i = pos.floor();
    final f = pos - i;
    return i + 1 < v.length ? v[i] + (v[i + 1] - v[i]) * f : v[i];
  }

  @override
  void paint(Canvas c, Size s) {
    final todos = [for (final g in grupos) ...g.$3];
    if (todos.isEmpty) return;
    const izq = 122.0, abajo = 22.0;
    final lo = (todos.reduce(math.min) / 2).floor() * 2.0 - 2;
    final hi = (todos.reduce(math.max) / 2).ceil() * 2.0 + 2;
    double px(double v) => izq + (s.width - izq - 8) * (v - lo) / (hi - lo);
    final alto = (s.height - abajo) / grupos.length;
    for (var v = lo; v <= hi; v += 4) {
      c.drawLine(
        Offset(px(v), 0),
        Offset(px(v), s.height - abajo),
        trazo(e.p.border),
      );
      texto(c, 'Bs ${_n(v)}', Offset(px(v), s.height), ax: .5, ay: 1);
    }
    for (final (i, g) in grupos.indexed) {
      final y = alto * i + alto / 2;
      texto(c, g.$1, Offset(0, y), max: izq - 8);
      final v = [...g.$3]..sort();
      if (v.isEmpty) continue;
      final q1 = _cuantil(v, .25), med = _cuantil(v, .5), q3 = _cuantil(v, .75);
      final caja = Rect.fromLTRB(
        px(q1),
        y - 9,
        math.max(px(q3), px(q1) + 2),
        y + 9,
      );
      c.drawLine(
        Offset(px(v.first), y),
        Offset(px(v.last), y),
        trazo(e.p.textSecondary, 1.5),
      );
      for (final x in [v.first, v.last]) {
        c.drawLine(
          Offset(px(x), y - 6),
          Offset(px(x), y + 6),
          trazo(e.p.textSecondary, 1.5),
        );
      }
      c.drawRRect(
        RRect.fromRectAndRadius(caja, const Radius.circular(4)),
        relleno(g.$2.withValues(alpha: .35)),
      );
      c.drawRRect(
        RRect.fromRectAndRadius(caja, const Radius.circular(4)),
        trazo(g.$2, 1.5),
      );
      c.drawLine(
        Offset(px(med), y - 10),
        Offset(px(med), y + 10),
        trazo(e.p.textPrimary, 2.5),
      );
      for (final (k, x) in v.indexed) {
        final o = Offset(px(x), y + 15 + (k % 2) * 3);
        c.drawCircle(o, 2.5, relleno(g.$2));
      }
      zona(
        Rect.fromLTWH(0, y - alto / 2, s.width, alto),
        '${g.$1}: mediana Bs ${_n(med, 2)} · de Bs ${_n(v.first, 2)} a Bs ${_n(v.last, 2)} · ${v.length} puntos',
      );
    }
  }
}

// --------------------------------------------------------- clasificación

/// Diagrama de tira de puntos: una fila por grupo, un punto por elemento.
class PintorTira extends Pintor {
  PintorTira(
    super.e, {
    required this.filas,
    required this.maximo,
    required this.unidad,
  });

  /// Nombre de la fila y sus puntos (valor, color, globo).
  final List<(String, List<(double, Color, String)>)> filas;
  final double maximo;
  final String unidad;

  @override
  void paint(Canvas c, Size s) {
    if (filas.isEmpty) return;
    const izq = 96.0, abajo = 22.0;
    double px(double v) =>
        izq + (s.width - izq - 12) * (v / maximo).clamp(0, 1);
    final alto = (s.height - abajo) / filas.length;
    final paso = maximo <= 24 ? 6.0 : (maximo / 4 / 6).ceil() * 6.0;
    for (var v = 0.0; v <= maximo + 1e-6; v += paso) {
      c.drawLine(
        Offset(px(v), 0),
        Offset(px(v), s.height - abajo),
        trazo(e.p.border),
      );
      texto(c, '${_n(v)} $unidad', Offset(px(v), s.height), ax: .5, ay: 1);
    }
    for (final (i, f) in filas.indexed) {
      final y = alto * i + alto / 2;
      texto(c, f.$1, Offset(0, y), max: izq - 8);
      c.drawLine(
        Offset(izq, y),
        Offset(s.width - 12, y),
        trazo(e.p.border.withValues(alpha: .6)),
      );
      for (final d in f.$2) {
        final o = Offset(px(d.$1), y);
        c.drawCircle(o, 7, relleno(e.p.surface));
        c.drawCircle(o, 5.5, relleno(d.$2));
        zona(Rect.fromCircle(center: o, radius: 9), d.$3);
      }
    }
  }
}

// ----------------------------------------------------- cambio en el tiempo

/// Línea diaria con área suave y marcadores en el máximo y el último día.
class PintorLinea extends Pintor {
  PintorLinea(
    super.e, {
    required this.dias,
    required this.valores,
    required this.color,
    required this.nombre,
  });
  final List<DateTime> dias;
  final List<int> valores;
  final Color color;
  final String nombre;

  @override
  void paint(Canvas c, Size s) {
    final n = valores.length;
    if (n < 2) return;
    const izq = 28.0, abajo = 22.0, arriba = 18.0;
    final maximo = math.max(1, valores.reduce(math.max));
    final tope = (maximo / 2).ceil() * 2;
    double px(int i) => izq + (s.width - izq - 8) * i / (n - 1);
    double py(num v) =>
        s.height - abajo - (s.height - abajo - arriba) * v / tope;
    for (final v in [0, tope ~/ 2, tope]) {
      reglaHorizontal(c, py(v), izq, s.width);
      texto(c, '$v', Offset(izq - 6, py(v)), ax: 1);
    }
    final linea = Path()..moveTo(px(0), py(valores[0]));
    for (var i = 1; i < n; i++) {
      linea.lineTo(px(i), py(valores[i]));
    }
    final area = Path.from(linea)
      ..lineTo(px(n - 1), py(0))
      ..lineTo(px(0), py(0))
      ..close();
    c.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .22), color.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, arriba, s.width, s.height - abajo)),
    );
    c.drawPath(linea, trazo(color, 2));
    final iMax = valores.indexOf(maximo);
    for (final i in {iMax, n - 1}) {
      final o = Offset(px(i), py(valores[i]));
      c.drawCircle(o, 6, relleno(e.p.surface));
      c.drawCircle(o, 4.5, relleno(color));
      texto(
        c,
        '${valores[i]}',
        o - const Offset(0, 9),
        ax: .5,
        ay: 1,
        estilo: e.valor,
      );
    }
    for (var i = 0; i < n; i++) {
      if (i % 7 == (n - 1) % 7) {
        texto(
          c,
          '${dias[i].day}/${dias[i].month}',
          Offset(px(i), s.height),
          ax: i == 0 ? 0 : (i == n - 1 ? 1 : .5),
          ay: 1,
        );
      }
      final w = (s.width - izq) / n;
      zona(
        Rect.fromLTWH(px(i) - w / 2, 0, w, s.height),
        '${dias[i].day}/${dias[i].month}: ${valores[i]} $nombre',
      );
    }
  }
}

/// Mapa de calor calendario: columnas = semanas, filas = días.
class PintorCalendario extends Pintor {
  PintorCalendario(
    super.e, {
    required this.dias,
    required this.valores,
    required this.color,
    required this.nombre,
  });
  final List<DateTime> dias;
  final List<int> valores;
  final Color Function(double t) color;
  final String nombre;
  static const _nombres = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];

  @override
  void paint(Canvas c, Size s) {
    if (dias.isEmpty) return;
    const izq = 34.0, arriba = 18.0;
    final lunes = dias.first.subtract(Duration(days: dias.first.weekday - 1));
    final semanas = (dias.last.difference(lunes).inDays ~/ 7) + 1;
    final lado = math.min((s.width - izq) / semanas, (s.height - arriba) / 7);
    final maximo = math.max(1, valores.reduce(math.max));
    for (var d = 0; d < 7; d++) {
      if (d.isEven) {
        texto(c, _nombres[d], Offset(0, arriba + lado * (d + .5)));
      }
    }
    for (var w = 0; w < semanas; w++) {
      final inicio = lunes.add(Duration(days: 7 * w));
      texto(
        c,
        '${inicio.day}/${inicio.month}',
        Offset(izq + lado * w + 2, 0),
        ay: 0,
      );
    }
    for (final (i, dia) in dias.indexed) {
      final w = dia.difference(lunes).inDays ~/ 7;
      final d = dia.weekday - 1;
      final r = Rect.fromLTWH(
        izq + lado * w + 1,
        arriba + lado * d + 1,
        lado - 2,
        lado - 2,
      );
      final v = valores[i];
      c.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(4)),
        relleno(v == 0 ? e.p.surfaceMuted : color(v / maximo)),
      );
      zona(r, '${_nombres[d]} ${dia.day}/${dia.month}: $v $nombre');
    }
  }
}

// --------------------------------------------------------------- magnitud

/// Marimekko: el ancho de cada columna es su total, y las capas su reparto.
class PintorMarimekko extends Pintor {
  PintorMarimekko(
    super.e, {
    required this.columnas,
    required this.capas,
    required this.colores,
  });

  /// Nombre de la columna y cantidad por capa (en el orden de [capas]).
  final List<(String, List<int>)> columnas;
  final List<String> capas;
  final List<Color> colores;

  @override
  void paint(Canvas c, Size s) {
    const abajo = 34.0, izq = 34.0;
    final total = columnas.fold<int>(
      0,
      (t, col) => t + col.$2.fold(0, (a, b) => a + b),
    );
    if (total == 0) return;
    final ancho = s.width - izq;
    final alto = s.height - abajo;
    for (final v in [0, 50, 100]) {
      texto(c, '$v %', Offset(izq - 6, alto - alto * v / 100), ax: 1);
    }
    var x = izq;
    for (final col in columnas) {
      final suma = col.$2.fold<int>(0, (a, b) => a + b);
      if (suma == 0) continue;
      final w = ancho * suma / total;
      var y = alto;
      for (final (k, n) in col.$2.indexed) {
        if (n == 0) continue;
        final h = alto * n / suma;
        final r = Rect.fromLTWH(x + 1, y - h + 1, w - 2, h - 2);
        c.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(4)),
          relleno(colores[k]),
        );
        zona(
          r,
          '${col.$1} · ${capas[k]}: $n de $suma (${_n(100 * n / suma)} %)',
        );
        y -= h;
      }
      texto(c, col.$1, Offset(x + w / 2, alto + 4), ax: .5, ay: 0, max: w - 2);
      texto(
        c,
        '$suma',
        Offset(x + w / 2, s.height),
        ax: .5,
        ay: 1,
        estilo: e.valor,
      );
      x += w;
    }
  }
}

// --------------------------------------------------------- parte de un todo

/// Anillo con el total en el centro.
class PintorAnillo extends Pintor {
  PintorAnillo(
    super.e, {
    required this.partes,
    required this.centro,
    required this.subtitulo,
  });
  final List<(String, int, Color)> partes;
  final String centro, subtitulo;

  @override
  void paint(Canvas c, Size s) {
    final total = partes.fold<int>(0, (t, p) => t + p.$2);
    if (total == 0) return;
    final radio = math.min(s.width, s.height) / 2 - 6;
    final o = Offset(s.width / 2, s.height / 2);
    const grosor = 26.0;
    var ang = -math.pi / 2;
    for (final p in partes) {
      if (p.$2 == 0) continue;
      final barrido = 2 * math.pi * p.$2 / total;
      c.drawArc(
        Rect.fromCircle(center: o, radius: radio - grosor / 2),
        ang + .03,
        barrido - .06,
        false,
        Paint()
          ..color = p.$3
          ..style = PaintingStyle.stroke
          ..strokeWidth = grosor,
      );
      final medio = ang + barrido / 2;
      final pos =
          o + Offset(math.cos(medio), math.sin(medio)) * (radio - grosor / 2);
      zona(
        Rect.fromCircle(center: pos, radius: grosor * .9),
        '${p.$1}: ${p.$2} de $total (${_n(100 * p.$2 / total)} %)',
      );
      ang += barrido;
    }
    texto(
      c,
      centro,
      o - const Offset(0, 8),
      ax: .5,
      estilo: e.fuerte.copyWith(fontSize: 26),
    );
    texto(c, subtitulo, o + const Offset(0, 16), ax: .5);
  }
}

/// Diagrama de Venn de tres conjuntos con el conteo de cada región.
class PintorVenn extends Pintor {
  PintorVenn(
    super.e, {
    required this.nombres,
    required this.colores,
    required this.regiones,
  });
  final List<String> nombres;
  final List<Color> colores;

  /// Conteo por región; la clave es la máscara de bits (1 = A, 2 = B, 4 = C).
  final Map<int, int> regiones;

  @override
  void paint(Canvas c, Size s) {
    final r = math.min(s.width / 3.6, (s.height - 36) / 3.1);
    final cx = s.width / 2, cy = (s.height - 20) / 2 + 6;
    final d = r * .62;
    final centros = [
      Offset(cx - d * .87, cy - d * .5),
      Offset(cx + d * .87, cy - d * .5),
      Offset(cx, cy + d),
    ];
    for (final (i, o) in centros.indexed) {
      c.drawCircle(o, r, relleno(colores[i].withValues(alpha: .28)));
      c.drawCircle(o, r, trazo(colores[i], 2));
    }
    // Rótulos de cada conjunto, por fuera.
    final fuera = [
      centros[0] + Offset(-r * 1.05, -r * .95),
      centros[1] + Offset(r * 1.05, -r * .95),
      centros[2] + Offset(0, r + 12),
    ];
    for (final (i, o) in fuera.indexed) {
      final total = regiones.entries
          .where((x) => x.key & (1 << i) != 0)
          .fold<int>(0, (t, x) => t + x.value);
      texto(c, '${nombres[i]} · $total', o, ax: .5, estilo: e.fuerte);
    }
    Offset pos(int mask) {
      final dentro = [
        for (var i = 0; i < 3; i++)
          if (mask & (1 << i) != 0) centros[i],
      ];
      final fueraDe = [
        for (var i = 0; i < 3; i++)
          if (mask & (1 << i) == 0) centros[i],
      ];
      var p = dentro.reduce((a, b) => a + b) / dentro.length.toDouble();
      for (final f in fueraDe) {
        p += (p - f) * (dentro.length == 1 ? .2 : .3);
      }
      return p;
    }

    for (var mask = 1; mask < 8; mask++) {
      final n = regiones[mask] ?? 0;
      final o = pos(mask);
      texto(c, '$n', o, ax: .5, estilo: e.valor.copyWith(fontSize: 14));
      final nombres0 = [
        for (var i = 0; i < 3; i++)
          if (mask & (1 << i) != 0) nombres[i],
      ];
      zona(
        Rect.fromCircle(center: o, radius: 16),
        '$n ${n == 1 ? 'punto vende' : 'puntos venden'} ${nombres0.length == 1 ? 'solo ${nombres0.first}' : nombres0.join(' + ')}',
      );
    }
  }
}
