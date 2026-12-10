import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Trazos de una firma, con coordenadas normalizadas (0-1) para que se
/// dibuje igual en cualquier tamaño de pantalla y en el PDF.
typedef Trazos = List<List<(double, double)>>;

/// Controla la firma: guarda los trazos y avisa cuando cambian.
class FirmaController extends ChangeNotifier {
  final Trazos trazos = [];

  bool get vacia => trazos.where((t) => t.length > 1).isEmpty;

  void _empezar((double, double) p) {
    trazos.add([p]);
    notifyListeners();
  }

  void _seguir((double, double) p) {
    if (trazos.isEmpty) return;
    trazos.last.add(p);
    notifyListeners();
  }

  void deshacer() {
    if (trazos.isEmpty) return;
    trazos.removeLast();
    notifyListeners();
  }

  void limpiar() {
    trazos.clear();
    notifyListeners();
  }
}

/// Recuadro donde se firma con el dedo (o el mouse en la web).
class FirmaPad extends StatelessWidget {
  const FirmaPad({super.key, required this.controller, this.alto = 180});
  final FirmaController controller;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Semantics(
      label: 'Recuadro de firma. Dibuja tu firma con el dedo.',
      child: Container(
        height: alto,
        decoration: BoxDecoration(
          color: p.dark ? p.surfaceElevated : Colors.white,
          borderRadius: BorderRadius.circular(Space.rButton),
          border: Border.all(color: p.border, width: 1.4),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, c) {
            (double, double) norm(Offset o) => (
              (o.dx / c.maxWidth).clamp(0, 1).toDouble(),
              (o.dy / c.maxHeight).clamp(0, 1).toDouble(),
            );
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              // Evita que la lista se desplace mientras se firma.
              onVerticalDragStart: (d) =>
                  controller._empezar(norm(d.localPosition)),
              onVerticalDragUpdate: (d) =>
                  controller._seguir(norm(d.localPosition)),
              onHorizontalDragStart: (d) =>
                  controller._empezar(norm(d.localPosition)),
              onHorizontalDragUpdate: (d) =>
                  controller._seguir(norm(d.localPosition)),
              onTapDown: (d) => controller._empezar(norm(d.localPosition)),
              child: Stack(
                children: [
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 38,
                    child: Container(height: 1, color: p.border),
                  ),
                  Positioned(
                    left: 20,
                    bottom: 14,
                    child: Text(
                      t.caps('Firma aquí'),
                      style: t.label(color: p.textDisabled),
                    ),
                  ),
                  Positioned.fill(
                    child: ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) => CustomPaint(
                        painter: FirmaPainter(
                          controller.trazos,
                          color: p.dark ? p.accent : const Color(0xFF1F2A5C),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Dibuja trazos normalizados con líneas suaves.
class FirmaPainter extends CustomPainter {
  FirmaPainter(this.trazos, {required this.color, this.grosor = 2.6});
  final Trazos trazos;
  final Color color;
  final double grosor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = grosor
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final t in trazos) {
      if (t.isEmpty) continue;
      final path = Path()
        ..moveTo(t.first.$1 * size.width, t.first.$2 * size.height);
      if (t.length == 1) {
        canvas.drawCircle(
          Offset(t.first.$1 * size.width, t.first.$2 * size.height),
          grosor / 2,
          paint..style = PaintingStyle.fill,
        );
        paint.style = PaintingStyle.stroke;
        continue;
      }
      for (var i = 1; i < t.length; i++) {
        final a = t[i - 1], b = t[i];
        final medio = Offset(
          (a.$1 + b.$1) / 2 * size.width,
          (a.$2 + b.$2) / 2 * size.height,
        );
        path.quadraticBezierTo(
          a.$1 * size.width,
          a.$2 * size.height,
          medio.dx,
          medio.dy,
        );
      }
      path.lineTo(t.last.$1 * size.width, t.last.$2 * size.height);
      canvas.drawPath(path, paint);
    }
  }

  // Los trazos cambian dentro de la misma lista: siempre se repinta.
  @override
  bool shouldRepaint(FirmaPainter old) => true;
}

/// Firma ya guardada, solo para mostrar.
class FirmaVista extends StatelessWidget {
  const FirmaVista({super.key, required this.trazos, this.alto = 90});
  final Trazos trazos;
  final double alto;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: 'Firma',
      excludeSemantics: true,
      child: SizedBox(
        height: alto,
        width: double.infinity,
        child: CustomPaint(
          painter: FirmaPainter(
            trazos,
            color: p.dark ? p.accent : const Color(0xFF1F2A5C),
            grosor: 2.2,
          ),
        ),
      ),
    );
  }
}
