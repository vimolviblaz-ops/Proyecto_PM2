import 'package:material_ui/material_ui.dart';

/// Ilustración vectorial local, sin imágenes ni peticiones de red.
class BarrioArt extends StatelessWidget {
  const BarrioArt({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: 1.3,
      child: CustomPaint(painter: _BarrioPainter()),
    ),
  );
}

class _BarrioPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 260, size.height / 200);
    final paint = Paint();
    void rect(
      double x,
      double y,
      double w,
      double h,
      Color color, [
      double r = 5,
    ]) {
      paint.color = color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        paint,
      );
    }

    paint.color = const Color(0xFF2D6054);
    canvas.drawCircle(const Offset(138, 99), 83, paint);
    paint.color = const Color(0xFFD9F279);
    canvas.drawCircle(const Offset(206, 35), 14, paint);
    rect(25, 173, 215, 5, const Color(0xFF7A9B7A));
    rect(49, 73, 69, 100, const Color(0xFFE9ECCC));
    rect(44, 65, 79, 14, const Color(0xFFD9F279));
    rect(62, 91, 16, 22, const Color(0xFF579080));
    rect(89, 91, 16, 22, const Color(0xFF579080));
    rect(73, 134, 24, 39, const Color(0xFF21645A));
    rect(126, 106, 87, 67, const Color(0xFFF4D0A3));
    rect(121, 96, 97, 17, const Color(0xFFEAB475));
    for (var i = 0; i < 6; i++) {
      rect(
        121 + i * 16,
        96,
        16,
        23,
        i.isEven ? const Color(0xFFD9F279) : const Color(0xFFF7F5DB),
        2,
      );
    }
    rect(136, 130, 38, 26, const Color(0xFF579080));
    rect(183, 130, 19, 43, const Color(0xFF21645A));
    rect(21, 128, 7, 45, const Color(0xFF97AD72));
    paint.color = const Color(0xFFB8D67F);
    canvas.drawOval(const Rect.fromLTWH(8, 102, 34, 43), paint);
    rect(228, 142, 5, 31, const Color(0xFF97AD72));
    paint.color = const Color(0xFFD9F279);
    canvas.drawCircle(const Offset(230, 135), 15, paint);
    rect(148, 79, 43, 12, const Color(0xFFD9F279), 6);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
