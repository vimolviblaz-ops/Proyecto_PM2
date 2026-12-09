import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Dibujo de productos y de la tienda con volumen: degradados que imitan la
/// luz de la lámpara, brillos especulares, sombras suaves y perspectiva.
/// Nada es un rectángulo plano: todo lleva curvas, tapas y reflejos.

const _luz = Color(0xFFFFF4DC);

Paint _sombra(double alpha, double blur) => Paint()
  ..color = Colors.black.withValues(alpha: alpha)
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);

/// Degradado horizontal que da forma cilíndrica: borde oscuro, brillo
/// hacia la izquierda (de donde viene la luz) y caída hacia la derecha.
Shader _cilindro(Rect r, Color c) => LinearGradient(
  colors: [
    Color.lerp(c, Colors.black, .45)!,
    Color.lerp(c, Colors.white, .28)!,
    c,
    Color.lerp(c, Colors.black, .2)!,
    Color.lerp(c, Colors.black, .55)!,
  ],
  stops: const [0, .28, .55, .82, 1],
).createShader(r);

void _brillo(Canvas canvas, Rect r) {
  final b = Rect.fromLTWH(
    r.left + r.width * .2,
    r.top + r.height * .12,
    r.width * .12,
    r.height * .6,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(b, Radius.circular(b.width)),
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: .7),
          Colors.white.withValues(alpha: 0),
        ],
      ).createShader(b),
  );
}

/// Dibuja un producto de la sección con la base centrada en [base] y una
/// altura aproximada de [h] (el ancho sale de la proporción de cada uno).
void pintarProducto(Canvas canvas, String seccion, Offset base, double h) {
  // Sombra de contacto, achatada como una elipse sobre la repisa.
  canvas.drawOval(
    Rect.fromCenter(
      center: base.translate(h * .06, 0),
      width: h * .7,
      height: h * .12,
    ),
    _sombra(.35, h * .05),
  );
  switch (seccion) {
    case 'Gas GLP':
      _garrafa(canvas, base, h);
    case 'Agua':
      _bidon(canvas, base, h);
    case 'Alimentos':
      _saco(canvas, base, h);
    case 'Higiene':
      _jabon(canvas, base, h);
    default:
      _rociador(canvas, base, h);
  }
}

void _garrafa(Canvas canvas, Offset b, double h) {
  const c = Color(0xFFD9541E);
  final w = h * .58;
  final cuerpo = Rect.fromLTWH(b.dx - w / 2, b.dy - h * .82, w, h * .8);
  // Aro de la base.
  final aro = Rect.fromLTWH(b.dx - w * .42, b.dy - h * .1, w * .84, h * .1);
  canvas.drawRRect(
    RRect.fromRectAndRadius(aro, Radius.circular(h * .03)),
    Paint()..shader = _cilindro(aro, const Color(0xFF6E6A66)),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(cuerpo, Radius.circular(w * .42)),
    Paint()..shader = _cilindro(cuerpo, c),
  );
  // Franja de la etiqueta.
  final franja = Rect.fromLTWH(cuerpo.left, cuerpo.top + h * .38, w, h * .1);
  canvas.save();
  canvas.clipRRect(RRect.fromRectAndRadius(cuerpo, Radius.circular(w * .42)));
  canvas.drawRect(
    franja,
    Paint()..shader = _cilindro(franja, const Color(0xFFF2E6D0)),
  );
  canvas.restore();
  // Válvula y asa.
  final valvula = Rect.fromLTWH(
    b.dx - w * .1,
    cuerpo.top - h * .12,
    w * .2,
    h * .14,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(valvula, Radius.circular(h * .02)),
    Paint()..shader = _cilindro(valvula, const Color(0xFFB9B4AC)),
  );
  canvas.drawArc(
    Rect.fromCenter(
      center: Offset(b.dx, cuerpo.top + h * .02),
      width: w * .7,
      height: h * .26,
    ),
    math.pi,
    math.pi,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * .035
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF8E3410),
  );
  _brillo(canvas, cuerpo);
}

void _bidon(Canvas canvas, Offset b, double h) {
  const c = Color(0xFF4FA8DE);
  final w = h * .56;
  final cuerpo = Rect.fromLTWH(b.dx - w / 2, b.dy - h * .78, w, h * .78);
  final rr = RRect.fromRectAndCorners(
    cuerpo,
    topLeft: Radius.circular(w * .45),
    topRight: Radius.circular(w * .45),
    bottomLeft: Radius.circular(w * .18),
    bottomRight: Radius.circular(w * .18),
  );
  canvas.drawRRect(
    rr,
    Paint()..shader = _cilindro(cuerpo, c.withValues(alpha: .82)),
  );
  // Nivel del agua, un poco más oscuro, con su superficie elíptica.
  final agua = Rect.fromLTWH(cuerpo.left, cuerpo.top + h * .22, w, h * .56);
  canvas.save();
  canvas.clipRRect(rr);
  canvas.drawRect(
    agua,
    Paint()..shader = _cilindro(agua, const Color(0xFF1F78B8)),
  );
  canvas.drawOval(
    Rect.fromCenter(center: Offset(b.dx, agua.top), width: w, height: h * .07),
    Paint()..color = const Color(0xFF8FD0F5).withValues(alpha: .8),
  );
  // Anillos del envase.
  for (final y in [.45, .62]) {
    canvas.drawLine(
      Offset(cuerpo.left, cuerpo.top + h * y),
      Offset(cuerpo.right, cuerpo.top + h * y),
      Paint()
        ..color = Colors.white.withValues(alpha: .18)
        ..strokeWidth = h * .02,
    );
  }
  canvas.restore();
  final tapa = Rect.fromLTWH(
    b.dx - w * .16,
    cuerpo.top - h * .1,
    w * .32,
    h * .12,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(tapa, Radius.circular(h * .03)),
    Paint()..shader = _cilindro(tapa, const Color(0xFF1756A8)),
  );
  _brillo(canvas, cuerpo);
}

void _saco(Canvas canvas, Offset b, double h) {
  const c = Color(0xFFD8C29A);
  final w = h * .7;
  final path = Path()
    ..moveTo(b.dx - w * .42, b.dy)
    ..cubicTo(
      b.dx - w * .62,
      b.dy - h * .3,
      b.dx - w * .5,
      b.dy - h * .62,
      b.dx - w * .3,
      b.dy - h * .78,
    )
    ..quadraticBezierTo(b.dx, b.dy - h * .7, b.dx + w * .3, b.dy - h * .78)
    ..cubicTo(
      b.dx + w * .5,
      b.dy - h * .62,
      b.dx + w * .62,
      b.dy - h * .3,
      b.dx + w * .42,
      b.dy,
    )
    ..quadraticBezierTo(b.dx, b.dy + h * .04, b.dx - w * .42, b.dy)
    ..close();
  final r = path.getBounds();
  canvas.drawPath(path, Paint()..shader = _cilindro(r, c));
  // Boca del saco atada.
  final boca = Path()
    ..moveTo(b.dx - w * .3, b.dy - h * .78)
    ..quadraticBezierTo(
      b.dx - w * .1,
      b.dy - h * .98,
      b.dx - w * .16,
      b.dy - h * 1.02,
    )
    ..lineTo(b.dx + w * .16, b.dy - h * 1.02)
    ..quadraticBezierTo(
      b.dx + w * .1,
      b.dy - h * .98,
      b.dx + w * .3,
      b.dy - h * .78,
    )
    ..close();
  canvas.drawPath(
    boca,
    Paint()
      ..shader = _cilindro(boca.getBounds(), Color.lerp(c, Colors.black, .1)!),
  );
  canvas.drawLine(
    Offset(b.dx - w * .14, b.dy - h * .82),
    Offset(b.dx + w * .14, b.dy - h * .82),
    Paint()
      ..color = const Color(0xFF7A4E2A)
      ..strokeWidth = h * .04
      ..strokeCap = StrokeCap.round,
  );
  // Etiqueta impresa.
  final et = Rect.fromCenter(
    center: Offset(b.dx, b.dy - h * .38),
    width: w * .5,
    height: h * .2,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(et, Radius.circular(h * .04)),
    Paint()..color = const Color(0xFF2E7D4F).withValues(alpha: .85),
  );
  _brillo(canvas, r);
}

void _jabon(Canvas canvas, Offset b, double h) {
  const c = Color(0xFFE88BB0);
  final w = h * .44;
  final cuerpo = Rect.fromLTWH(b.dx - w / 2, b.dy - h * .7, w, h * .7);
  canvas.drawRRect(
    RRect.fromRectAndRadius(cuerpo, Radius.circular(w * .35)),
    Paint()..shader = _cilindro(cuerpo, c),
  );
  final cuello = Rect.fromLTWH(
    b.dx - w * .14,
    cuerpo.top - h * .1,
    w * .28,
    h * .12,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(cuello, Radius.circular(h * .02)),
    Paint()..shader = _cilindro(cuello, const Color(0xFFF4F1EC)),
  );
  // Dosificador.
  final p = Path()
    ..moveTo(b.dx - w * .08, cuerpo.top - h * .1)
    ..lineTo(b.dx - w * .08, cuerpo.top - h * .22)
    ..lineTo(b.dx + w * .45, cuerpo.top - h * .22)
    ..lineTo(b.dx + w * .45, cuerpo.top - h * .17);
  canvas.drawPath(
    p,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * .05
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFE9E4DC),
  );
  final et = Rect.fromCenter(
    center: Offset(b.dx, b.dy - h * .35),
    width: w * .7,
    height: h * .22,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(et, Radius.circular(h * .05)),
    Paint()..color = Colors.white.withValues(alpha: .75),
  );
  _brillo(canvas, cuerpo);
}

void _rociador(Canvas canvas, Offset b, double h) {
  const c = Color(0xFF3FAF6A);
  final w = h * .46;
  final cuerpo = Path()
    ..moveTo(b.dx - w / 2, b.dy - h * .05)
    ..quadraticBezierTo(b.dx - w / 2, b.dy, b.dx - w * .4, b.dy)
    ..lineTo(b.dx + w * .4, b.dy)
    ..quadraticBezierTo(b.dx + w / 2, b.dy, b.dx + w / 2, b.dy - h * .05)
    ..lineTo(b.dx + w * .42, b.dy - h * .58)
    ..quadraticBezierTo(b.dx + w * .2, b.dy - h * .7, b.dx, b.dy - h * .7)
    ..quadraticBezierTo(
      b.dx - w * .2,
      b.dy - h * .7,
      b.dx - w * .42,
      b.dy - h * .58,
    )
    ..close();
  final r = cuerpo.getBounds();
  canvas.drawPath(cuerpo, Paint()..shader = _cilindro(r, c));
  // Gatillo y boquilla.
  final cabeza = Path()
    ..moveTo(b.dx - w * .2, b.dy - h * .7)
    ..lineTo(b.dx - w * .2, b.dy - h * .9)
    ..quadraticBezierTo(b.dx, b.dy - h * .98, b.dx + w * .55, b.dy - h * .9)
    ..lineTo(b.dx + w * .55, b.dy - h * .82)
    ..lineTo(b.dx + w * .2, b.dy - h * .8)
    ..lineTo(b.dx + w * .2, b.dy - h * .7)
    ..close();
  canvas.drawPath(
    cabeza,
    Paint()..shader = _cilindro(cabeza.getBounds(), const Color(0xFFF0EDE6)),
  );
  canvas.drawLine(
    Offset(b.dx + w * .12, b.dy - h * .8),
    Offset(b.dx + w * .2, b.dy - h * .64),
    Paint()
      ..color = const Color(0xFFCFC9BF)
      ..strokeWidth = h * .05
      ..strokeCap = StrokeCap.round,
  );
  final et = Rect.fromCenter(
    center: Offset(b.dx, b.dy - h * .3),
    width: w * .72,
    height: h * .22,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(et, Radius.circular(h * .05)),
    Paint()..color = const Color(0xFFFFF7D6).withValues(alpha: .85),
  );
  _brillo(canvas, r);
}

/// Un producto suelto (para los estantes de la lista), lleno o como hueco.
class ProductoPainter extends CustomPainter {
  const ProductoPainter({
    required this.seccion,
    required this.lleno,
    required this.hueco,
  });
  final String seccion;
  final bool lleno;
  final Color hueco;
  @override
  void paint(Canvas canvas, Size size) {
    final base = Offset(size.width / 2, size.height - 2);
    if (lleno) {
      pintarProducto(canvas, seccion, base, size.height * .92);
    } else {
      // Hueco vacío: solo la marca de polvo donde estaba el producto.
      canvas.drawOval(
        Rect.fromCenter(
          center: base,
          width: size.height * .55,
          height: size.height * .12,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = hueco,
      );
    }
  }

  @override
  bool shouldRepaint(ProductoPainter o) =>
      o.seccion != seccion || o.lleno != lleno || o.hueco != hueco;
}

/// La tienda completa en perspectiva: pared con luz cálida, ventana con
/// rayos de sol, piso de madera que fuga hacia el fondo, estantería con
/// profundidad, mostrador, lámpara colgante y la vendedora que saluda.
///
/// Se dibuja en un lienzo virtual de 400 × 225 que se escala al ancho real.
class EscenaBodegaPainter extends CustomPainter {
  EscenaBodegaPainter({
    required this.secciones,
    required this.entrada,
    required this.vida,
    required this.oscuro,
    required this.acento,
    required this.colorEstado,
  }) : super(repaint: Listenable.merge([entrada, vida]));

  /// (sección, estado) en el orden en que se muestran.
  final List<(String, String)> secciones;
  final Animation<double> entrada, vida;
  final bool oscuro;
  final Color acento;
  final Color Function(String estado) colorEstado;

  static const ancho = 400.0, alto = 225.0;
  static const _horizonte = 150.0;
  static const _fuga = Offset(200, 60);

  @override
  void paint(Canvas canvas, Size size) {
    final e = entrada.value;
    final t = vida.value * 2 * math.pi;
    canvas.save();
    canvas.scale(size.width / ancho, size.height / alto);
    canvas.clipRect(const Rect.fromLTWH(0, 0, ancho, alto));

    _pared(canvas);
    _ventana(canvas, t);
    _piso(canvas);
    _estanteria(canvas, e);
    _lampara(canvas, t, e);
    _vendedora(canvas, t, e);
    _mostrador(canvas);
    _letrero(canvas, e);
    _ambiente(canvas, t);

    // Puerta que se abre: dos hojas que se deslizan hacia los costados.
    if (e < 1) {
      final abierta = Curves.easeInOutCubic.transform((e / .45).clamp(0, 1));
      final hoja = ancho / 2 * (1 - abierta);
      final madera = Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF5B3A22), Color(0xFF7A5132), Color(0xFF4A2E1A)],
        ).createShader(const Rect.fromLTWH(0, 0, ancho, alto));
      canvas.drawRect(Rect.fromLTWH(0, 0, hoja, alto), madera);
      canvas.drawRect(Rect.fromLTWH(ancho - hoja, 0, hoja, alto), madera);
      canvas.drawRect(Rect.fromLTWH(hoja - 6, 0, 6, alto), _sombra(.4, 6));
      canvas.drawRect(Rect.fromLTWH(ancho - hoja, 0, 6, alto), _sombra(.4, 6));
    }
    canvas.restore();
  }

  void _pared(Canvas canvas) {
    const pared = Rect.fromLTWH(0, 0, ancho, _horizonte);
    canvas.drawRect(
      pared,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: oscuro
              ? const [Color(0xFF3A332B), Color(0xFF241F1A)]
              : const [Color(0xFFF1E7D4), Color(0xFFD9C7A8)],
        ).createShader(pared),
    );
    // Zócalo con relieve.
    const zocalo = Rect.fromLTWH(0, _horizonte - 10, ancho, 10);
    canvas.drawRect(
      zocalo,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8C6A48), Color(0xFF5E4430)],
        ).createShader(zocalo),
    );
    // Paredes laterales: se oscurecen hacia las esquinas.
    for (final izquierda in [true, false]) {
      final r = Rect.fromLTWH(izquierda ? 0 : ancho - 70, 0, 70, alto);
      canvas.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: izquierda ? Alignment.centerLeft : Alignment.centerRight,
            end: izquierda ? Alignment.centerRight : Alignment.centerLeft,
            colors: [
              Colors.black.withValues(alpha: oscuro ? .5 : .28),
              Colors.black.withValues(alpha: 0),
            ],
          ).createShader(r),
      );
    }
  }

  void _ventana(Canvas canvas, double t) {
    const marco = Rect.fromLTWH(22, 28, 92, 70);
    canvas.drawRRect(
      RRect.fromRectAndRadius(marco.inflate(5), const Radius.circular(6)),
      Paint()..shader = _cilindro(marco.inflate(5), const Color(0xFF7A5536)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(marco, const Radius.circular(3)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: oscuro
              ? const [Color(0xFF1B2A4A), Color(0xFF3B4C78)]
              : const [Color(0xFF8CC8F2), Color(0xFFE5F3FB)],
        ).createShader(marco),
    );
    // Cerros de Cochabamba al fondo y una nube que se mueve.
    canvas.save();
    canvas.clipRect(marco);
    final cerros = Path()
      ..moveTo(marco.left, marco.bottom)
      ..lineTo(marco.left, marco.bottom - 22)
      ..quadraticBezierTo(
        marco.left + 25,
        marco.bottom - 42,
        marco.left + 50,
        marco.bottom - 26,
      )
      ..quadraticBezierTo(
        marco.left + 72,
        marco.bottom - 46,
        marco.right,
        marco.bottom - 24,
      )
      ..lineTo(marco.right, marco.bottom)
      ..close();
    canvas.drawPath(
      cerros,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: oscuro
              ? const [Color(0xFF2B3A3A), Color(0xFF1A2424)]
              : const [Color(0xFF7FA37A), Color(0xFF55785A)],
        ).createShader(marco),
    );
    final nx = marco.left + ((math.sin(t) + 1) / 2) * marco.width;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(nx, marco.top + 16), width: 30, height: 9),
      Paint()
        ..color = Colors.white.withValues(alpha: oscuro ? .15 : .85)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.restore();
    // Parteluces.
    final barra = Paint()..color = const Color(0xFF6A482D);
    canvas.drawRect(
      Rect.fromLTWH(marco.center.dx - 1.5, marco.top, 3, marco.height),
      barra,
    );
    canvas.drawRect(
      Rect.fromLTWH(marco.left, marco.center.dy - 1.5, marco.width, 3),
      barra,
    );
    // Rayos de sol que entran y caen en el piso.
    if (!oscuro) {
      final rayo = Path()
        ..moveTo(marco.left, marco.top)
        ..lineTo(marco.right, marco.top)
        ..lineTo(marco.right + 70, alto)
        ..lineTo(marco.left + 30, alto)
        ..close();
      canvas.drawPath(
        rayo,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _luz.withValues(alpha: .0),
              _luz.withValues(alpha: .28 + .05 * math.sin(t * 2)),
            ],
          ).createShader(rayo.getBounds())
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
  }

  void _piso(Canvas canvas) {
    const piso = Rect.fromLTWH(0, _horizonte, ancho, alto - _horizonte);
    canvas.drawRect(
      piso,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: oscuro
              ? const [Color(0xFF3A2A1E), Color(0xFF22170F)]
              : const [Color(0xFFA9774C), Color(0xFF7C5232)],
        ).createShader(piso),
    );
    // Tablas que fugan hacia el centro.
    final tabla = Paint()
      ..color = Colors.black.withValues(alpha: .18)
      ..strokeWidth = .8;
    const k = (alto - _horizonte) / (alto - 60);
    for (var x = -400.0; x <= 800; x += 34) {
      final arriba = x + (_fuga.dx - x) * k;
      canvas.drawLine(Offset(x, alto), Offset(arriba, _horizonte), tabla);
    }
    // Juntas transversales, más juntas cuanto más lejos (perspectiva).
    for (var i = 1; i < 6; i++) {
      final y = _horizonte + (alto - _horizonte) * math.pow(i / 6, 1.6);
      canvas.drawLine(Offset(0, y), Offset(ancho, y), tabla..strokeWidth = .5);
    }
    // Brillo del barniz bajo la lámpara.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(240, 182), width: 220, height: 40),
      Paint()
        ..color = _luz.withValues(alpha: oscuro ? .1 : .22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
  }

  /// Estantería de tres repisas con canto, cara superior en perspectiva y
  /// costados. Cada sección ocupa medio estante.
  void _estanteria(Canvas canvas, double e) {
    const x0 = 196.0, x1 = 388.0;
    const repisas = [58.0, 98.0, 138.0];
    // Fondo del mueble.
    const fondo = Rect.fromLTRB(x0, 18, x1, 142);
    canvas.drawRect(fondo.translate(6, 6), _sombra(.35, 8));
    canvas.drawRect(
      fondo,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: oscuro
              ? const [Color(0xFF2E2118), Color(0xFF1E150F)]
              : const [Color(0xFF8A5F3D), Color(0xFF6B4529)],
        ).createShader(fondo),
    );
    // Sombra interna en la parte alta de cada nicho.
    for (final y in [18.0, ...repisas.take(2)]) {
      final r = Rect.fromLTRB(x0, y, x1, y + 14);
      canvas.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: .45),
              Colors.black.withValues(alpha: 0),
            ],
          ).createShader(r),
      );
    }
    // Productos: 6 huecos (3 repisas × 2 mitades).
    const mitad = (x1 - x0) / 2;
    for (var i = 0; i < secciones.length && i < 6; i++) {
      final (seccion, estado) = secciones[i];
      final y = repisas[i ~/ 2];
      final xa = x0 + (i % 2) * mitad;
      final n = switch (estado) {
        'Disponible' => 4,
        'Poco stock' => 2,
        _ => 0,
      };
      for (var k = 0; k < n; k++) {
        // Caen a la repisa uno tras otro con rebote.
        final inicio = .45 + i * .06 + k * .03;
        final p = ((e - inicio) / .25).clamp(0.0, 1.0);
        if (p == 0) continue;
        final caida = (1 - Curves.bounceOut.transform(p)) * 30;
        pintarProducto(
          canvas,
          seccion,
          Offset(xa + 18 + k * (mitad - 30) / 3.2, y - 1 - caida),
          25,
        );
      }
    }
    // Repisas con volumen: cara superior en perspectiva y canto frontal.
    for (final y in repisas) {
      final top = Path()
        ..moveTo(x0, y)
        ..lineTo(x1, y)
        ..lineTo(x1 + 4, y + 3)
        ..lineTo(x0 - 4, y + 3)
        ..close();
      canvas.drawPath(top, Paint()..color = const Color(0xFFB98A5E));
      final canto = Rect.fromLTRB(x0 - 4, y + 3, x1 + 4, y + 11);
      canvas.drawRRect(
        RRect.fromRectAndRadius(canto, const Radius.circular(1.5)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF9C6E47), Color(0xFF5A3A22)],
          ).createShader(canto),
      );
    }
    // Costados.
    for (final x in [x0 - 6.0, x1]) {
      final r = Rect.fromLTWH(x, 14, 6, 132);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(2)),
        Paint()..shader = _cilindro(r, const Color(0xFF7E5535)),
      );
    }
    // Etiquetas pegadas al canto de cada repisa, con el color del estado.
    for (var i = 0; i < secciones.length && i < 6; i++) {
      final (seccion, estado) = secciones[i];
      final y = repisas[i ~/ 2];
      final xa = x0 + (i % 2) * mitad;
      // Etiqueta de precio colgando del canto con el color del estado.
      final et = Rect.fromLTWH(xa + mitad / 2 - 26, y + 4, 52, 6.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(et, const Radius.circular(3)),
        Paint()..color = colorEstado(estado),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: estado == 'Agotado' ? 'AGOTADO' : seccion.toUpperCase(),
          style: const TextStyle(
            fontSize: 5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: .3,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: et.width - 4);
      tp.paint(
        canvas,
        Offset(et.center.dx - tp.width / 2, et.center.dy - tp.height / 2),
      );
    }
  }

  void _lampara(Canvas canvas, double t, double e) {
    const c = Offset(168, 22);
    final enc = ((e - .3) / .3).clamp(0.0, 1.0);
    final parpadeo = .92 + .08 * math.sin(t * 7) * math.sin(t * 3);
    // Halo de luz cálida sobre todo el ambiente.
    canvas.drawCircle(
      c.translate(0, 30),
      150,
      Paint()
        ..shader = ui.Gradient.radial(c.translate(0, 30), 150, [
          _luz.withValues(alpha: (oscuro ? .35 : .45) * enc * parpadeo),
          _luz.withValues(alpha: 0),
        ])
        ..blendMode = BlendMode.screen,
    );
    canvas.drawLine(
      const Offset(168, 0),
      c,
      Paint()
        ..color = const Color(0xFF2A2420)
        ..strokeWidth = 1.2,
    );
    // Pantalla metálica abovedada.
    final pantalla = Path()
      ..moveTo(c.dx - 18, c.dy + 12)
      ..quadraticBezierTo(c.dx - 16, c.dy - 2, c.dx, c.dy - 2)
      ..quadraticBezierTo(c.dx + 16, c.dy - 2, c.dx + 18, c.dy + 12)
      ..close();
    canvas.drawPath(
      pantalla,
      Paint()
        ..shader = _cilindro(pantalla.getBounds(), const Color(0xFF2F5D50)),
    );
    // Foco encendido.
    canvas.drawCircle(
      c.translate(0, 13),
      5,
      Paint()
        ..color = Color.lerp(
          const Color(0xFF9A948A),
          const Color(0xFFFFF1C4),
          enc,
        )!
        ..maskFilter = MaskFilter.blur(BlurStyle.solid, 3 * enc + .1),
    );
  }

  /// La vendedora: cuerpo, mandil, cabeza con sombreado de piel, cabello con
  /// trenzas y un brazo que saluda. Respira y parpadea.
  void _vendedora(Canvas canvas, double t, double e) {
    final aparece = ((e - .35) / .3).clamp(0.0, 1.0);
    if (aparece == 0) return;
    final respira = math.sin(t * 2) * .8;
    canvas.save();
    canvas.translate(118, 4 * (1 - Curves.easeOut.transform(aparece)));
    final opac = aparece;

    // Sombra sobre la pared.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(10, 120), width: 70, height: 110),
      _sombra(.18 * opac, 12),
    );

    // Torso con hombros redondeados.
    final torso = Path()
      ..moveTo(-26, 150)
      ..cubicTo(-28, 110, -26, 92 - respira, -12, 88 - respira)
      ..quadraticBezierTo(0, 85 - respira, 12, 88 - respira)
      ..cubicTo(26, 92 - respira, 28, 110, 26, 150)
      ..close();
    final rt = torso.getBounds();
    canvas.drawPath(
      torso,
      Paint()
        ..shader = _cilindro(
          rt,
          Color.lerp(
            acento,
            const Color(0xFF8E2F45),
            .35,
          )!.withValues(alpha: opac),
        ),
    );
    // Mandil blanco con bolsillo.
    final mandil = Path()
      ..moveTo(-15, 104)
      ..quadraticBezierTo(0, 100, 15, 104)
      ..lineTo(18, 150)
      ..lineTo(-18, 150)
      ..close();
    canvas.drawPath(
      mandil,
      Paint()
        ..shader = _cilindro(
          mandil.getBounds(),
          const Color(0xFFF7F3EA).withValues(alpha: opac),
        ),
    );

    // Cuello y cabeza.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-5, 76 - respira, 10, 14),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFB27650).withValues(alpha: opac),
    );
    final cabeza = Offset(0, 64 - respira);
    // Trenzas detrás de los hombros.
    for (final lado in [-1.0, 1.0]) {
      final trenza = Path()
        ..moveTo(cabeza.dx + lado * 11, cabeza.dy + 2)
        ..quadraticBezierTo(
          cabeza.dx + lado * 18,
          cabeza.dy + 26,
          cabeza.dx + lado * 15,
          cabeza.dy + 48,
        );
      canvas.drawPath(
        trenza,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.5
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF1E1612).withValues(alpha: opac),
      );
    }
    final cara = Rect.fromCenter(center: cabeza, width: 25, height: 29);
    canvas.drawOval(
      cara,
      Paint()
        ..shader = ui.Gradient.radial(cabeza.translate(-4, -5), 18, [
          const Color(0xFFE6B28A).withValues(alpha: opac),
          const Color(0xFFA9683F).withValues(alpha: opac),
        ]),
    );
    // Cabello con raya al medio y brillo.
    final pelo = Path()
      ..moveTo(cara.left - 1, cabeza.dy + 2)
      ..cubicTo(
        cara.left - 2,
        cara.top - 4,
        cara.right + 2,
        cara.top - 4,
        cara.right + 1,
        cabeza.dy + 2,
      )
      ..quadraticBezierTo(cabeza.dx + 6, cara.top + 4, cabeza.dx, cara.top + 3)
      ..quadraticBezierTo(
        cabeza.dx - 6,
        cara.top + 4,
        cara.left - 1,
        cabeza.dy + 2,
      )
      ..close();
    canvas.drawPath(
      pelo,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cara.left, cara.top),
          Offset(cara.right, cabeza.dy),
          [
            const Color(0xFF4A3426).withValues(alpha: opac),
            const Color(0xFF140E0B).withValues(alpha: opac),
          ],
        ),
    );
    // Ojos que parpadean cada tanto.
    final parpadea = (vida.value * 4 % 1) > .96;
    for (final lado in [-1.0, 1.0]) {
      final ojo = Offset(cabeza.dx + lado * 5, cabeza.dy + 1);
      canvas.drawOval(
        Rect.fromCenter(center: ojo, width: 3.2, height: parpadea ? .6 : 3.6),
        Paint()..color = const Color(0xFF231812).withValues(alpha: opac),
      );
      if (!parpadea) {
        canvas.drawCircle(
          ojo.translate(-.6, -.7),
          .6,
          Paint()..color = Colors.white.withValues(alpha: opac),
        );
      }
      // Mejillas.
      canvas.drawCircle(
        Offset(cabeza.dx + lado * 7.5, cabeza.dy + 6),
        2.6,
        Paint()
          ..color = const Color(0xFFE07A6A).withValues(alpha: .35 * opac)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      );
    }
    // Sonrisa.
    canvas.drawArc(
      Rect.fromCenter(center: cabeza.translate(0, 7), width: 7, height: 4),
      .2,
      math.pi - .4,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF7A3B2A).withValues(alpha: opac),
    );

    // Brazo que saluda: hombro fijo, antebrazo que oscila.
    final saludo = math.sin(t * 3) * .35;
    final hombro = Offset(20, 94 - respira);
    canvas.save();
    canvas.translate(hombro.dx, hombro.dy);
    canvas.rotate(.55);
    _capsula(canvas, Offset.zero, const Offset(0, -22), 7.5, acento, opac);
    canvas.translate(0, -22);
    canvas.rotate(saludo + .2);
    _capsula(
      canvas,
      Offset.zero,
      const Offset(0, -18),
      6.5,
      const Color(0xFFC48A62),
      opac,
    );
    canvas.drawCircle(
      const Offset(0, -21),
      4.8,
      Paint()
        ..shader = ui.Gradient.radial(const Offset(-1.5, -22.5), 6, [
          const Color(0xFFE6B28A).withValues(alpha: opac),
          const Color(0xFFA9683F).withValues(alpha: opac),
        ]),
    );
    canvas.restore();
    // Otro brazo apoyado en el mostrador.
    _capsula(
      canvas,
      Offset(-20, 94 - respira),
      const Offset(-22, 134),
      7.5,
      acento,
      opac,
    );
    canvas.restore();
  }

  void _capsula(
    Canvas canvas,
    Offset a,
    Offset b,
    double grosor,
    Color c,
    double opac,
  ) {
    final r = Rect.fromPoints(a, b).inflate(grosor);
    canvas.drawLine(
      a,
      b,
      Paint()
        ..strokeWidth = grosor * 2
        ..strokeCap = StrokeCap.round
        ..shader = _cilindro(
          r,
          Color.lerp(c, const Color(0xFF8E2F45), .35)!.withValues(alpha: opac),
        ),
    );
  }

  void _mostrador(Canvas canvas) {
    // Cara superior en perspectiva.
    final tope = Path()
      ..moveTo(62, 136)
      ..lineTo(192, 136)
      ..lineTo(204, 146)
      ..lineTo(50, 146)
      ..close();
    canvas.drawPath(tope.shift(const Offset(4, 50)), _sombra(.35, 10));
    canvas.drawPath(
      tope,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD6B58C), Color(0xFFB8905F)],
        ).createShader(tope.getBounds()),
    );
    // Frente del mostrador con paneles y bordes redondeados.
    const frente = Rect.fromLTRB(50, 146, 204, 200);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        frente,
        bottomLeft: const Radius.circular(4),
        bottomRight: const Radius.circular(4),
      ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8C5E3A), Color(0xFF5E3C22)],
        ).createShader(frente),
    );
    for (var i = 0; i < 3; i++) {
      final panel = Rect.fromLTWH(58 + i * 49.0, 154, 40, 38);
      canvas.drawRRect(
        RRect.fromRectAndRadius(panel, const Radius.circular(4)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.black.withValues(alpha: .28),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          panel.translate(.8, .8),
          const Radius.circular(4),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .6
          ..color = Colors.white.withValues(alpha: .12),
      );
    }
    // Canto brillante del tope.
    canvas.drawLine(
      const Offset(50, 146),
      const Offset(204, 146),
      Paint()
        ..color = Colors.white.withValues(alpha: .35)
        ..strokeWidth = 1,
    );
    // Balanza sobre el mostrador.
    final plato = Rect.fromCenter(
      center: const Offset(170, 136),
      width: 26,
      height: 6,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(162, 126, 16, 10),
        const Radius.circular(3),
      ),
      Paint()
        ..shader = _cilindro(
          const Rect.fromLTWH(162, 126, 16, 10),
          const Color(0xFFDCD8D0),
        ),
    );
    canvas.drawOval(
      plato.translate(0, -12),
      Paint()..shader = _cilindro(plato, const Color(0xFFC9C3B8)),
    );
  }

  void _letrero(Canvas canvas, double e) {
    final p = ((e - .25) / .3).clamp(0.0, 1.0);
    if (p == 0) return;
    // El letrero cuelga y se balancea al llegar.
    final giro = math.sin(p * math.pi * 3) * (1 - p) * .25;
    canvas.save();
    canvas.translate(292, 4);
    canvas.rotate(giro);
    for (final x in [-30.0, 30.0]) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, 6),
        Paint()
          ..color = const Color(0xFF3A2D22)
          ..strokeWidth = 1,
      );
    }
    final r = Rect.fromCenter(
      center: const Offset(0, 11),
      width: 84,
      height: 12,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(r.translate(1.5, 2), const Radius.circular(4)),
      _sombra(.35, 2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(4)),
      Paint()..shader = _cilindro(r, acento),
    );
    final tp = TextPainter(
      text: const TextSpan(
        text: 'ABIERTO · BIENVENIDOS',
        style: TextStyle(
          fontSize: 6.4,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: .6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, r.center.dy - tp.height / 2));
    canvas.restore();
  }

  /// Motas de polvo flotando en la luz y viñeta de cámara.
  void _ambiente(Canvas canvas, double t) {
    final rnd = math.Random(7);
    for (var i = 0; i < 18; i++) {
      final bx = rnd.nextDouble() * ancho;
      final by = rnd.nextDouble() * alto;
      final fase = rnd.nextDouble() * 2 * math.pi;
      final pos = Offset(
        bx + math.sin(t + fase) * 6,
        (by - vida.value * 40 + alto) % alto,
      );
      canvas.drawCircle(
        pos,
        .6 + rnd.nextDouble() * .8,
        Paint()
          ..color = _luz.withValues(
            alpha: .25 + .25 * math.sin(t * 2 + fase).abs(),
          ),
      );
    }
    const r = Rect.fromLTWH(0, 0, ancho, alto);
    canvas.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          r.center,
          ancho * .62,
          [
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: oscuro ? .55 : .3),
          ],
          [.6, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(EscenaBodegaPainter o) =>
      o.secciones != secciones || o.oscuro != oscuro || o.acento != acento;
}
