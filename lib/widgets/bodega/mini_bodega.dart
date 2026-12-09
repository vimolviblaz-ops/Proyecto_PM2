import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/punto_distribucion.dart';
import '../../theme/app_theme.dart';
import '../common/status_pill.dart';

IconData iconoSeccion(String s) => switch (s) {
  'Gas GLP' => Icons.local_fire_department_outlined,
  'Agua' => Icons.water_drop_outlined,
  'Alimentos' => Icons.shopping_basket_outlined,
  'Higiene' => Icons.soap_outlined,
  _ => Icons.cleaning_services_outlined,
};

/// Cuántas cajas llenas muestra un estante según el estado.
int cajasLlenas(String estado) => switch (estado) {
  'Disponible' => 5,
  'Poco stock' => 2,
  _ => 0,
};

/// La tienda como una mini bodega: se despliega el toldo, aparece el
/// letrero y se llenan los estantes de cada sección con cajas del color de
/// su disponibilidad. Tocar un estante muestra su estado en palabras.
class MiniBodega extends StatefulWidget {
  const MiniBodega({super.key, required this.punto});
  final PuntoDistribucion punto;
  @override
  State<MiniBodega> createState() => _MiniBodegaState();
}

class _MiniBodegaState extends State<MiniBodega>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  String? _abierta;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_c.isAnimating && _c.value == 0) {
      if (reducirMovimiento(context)) {
        _c.value = 1;
      } else {
        _c.forward();
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Animation<double> _tramo(double a, double b) => CurvedAnimation(
    parent: _c,
    curve: Interval(a, b, curve: AppMotion.out),
  );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final secciones = widget.punto.secciones;
    final noVende = seccionesBodega
        .where((s) => !secciones.any((x) => x.$1 == s))
        .toList();
    final toldo = _tramo(0, .35);
    final letrero = _tramo(.2, .45);

    return Semantics(
      container: true,
      label:
          'Bodega de ${widget.punto.nombre}. ${secciones.map((s) => '${s.$1}: ${etiquetaEstado(s.$2)}').join('. ')}',
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(Space.rCard),
          boxShadow: p.cardShadow,
          border: p.dark ? Border.all(color: p.border) : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Toldo que se desenrolla.
            AnimatedBuilder(
              animation: toldo,
              builder: (_, _) => ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: toldo.value,
                  child: SizedBox(
                    height: 46,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _Toldo(
                        a: p.accent,
                        b: p.dark ? p.surfaceElevated : Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            FadeTransition(
              opacity: letrero,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, -.3),
                  end: Offset.zero,
                ).animate(letrero),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      Icon(Icons.storefront_rounded, color: p.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.caps('La bodega por dentro'),
                          style: t.label(color: p.accent),
                        ),
                      ),
                      Text(t.caps('toca un estante'), style: t.label()),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: LayoutBuilder(
                builder: (context, c) {
                  final columnas = c.maxWidth >= 560 ? 2 : 1;
                  final ancho = (c.maxWidth - 10 * (columnas - 1)) / columnas;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final (i, s) in secciones.indexed)
                        SizedBox(
                          width: ancho,
                          child: _Estante(
                            seccion: s.$1,
                            estado: s.$2,
                            principal: s.$1 == widget.punto.seccionPrincipal,
                            abierto: _abierta == s.$1,
                            aparicion: _tramo(
                              (.35 + i * .1).clamp(0, .8),
                              (.65 + i * .1).clamp(0, 1),
                            ),
                            onTap: () => setState(
                              () => _abierta = _abierta == s.$1 ? null : s.$1,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            if (noVende.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Text(
                  'No vende: ${noVende.join(', ')}',
                  style: t.secondary(12.5),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Estante extends StatelessWidget {
  const _Estante({
    required this.seccion,
    required this.estado,
    required this.principal,
    required this.abierto,
    required this.aparicion,
    required this.onTap,
  });
  final String seccion, estado;
  final bool principal, abierto;
  final Animation<double> aparicion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final color = p.estado(estado);
    final llenas = cajasLlenas(estado);
    return FadeTransition(
      opacity: aparicion,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(-.08, 0),
          end: Offset.zero,
        ).animate(aparicion),
        child: Material(
          color: p.surfaceElevated,
          borderRadius: BorderRadius.circular(Space.rRow + 4),
          child: InkWell(
            borderRadius: BorderRadius.circular(Space.rRow + 4),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(iconoSeccion(seccion), size: 18, color: color),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          principal ? '$seccion · principal' : seccion,
                          style: t.body(14, 650),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        t.caps(etiquetaEstado(estado)),
                        style: t.label(color: color),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Cajas sobre la repisa.
                  AnimatedBuilder(
                    animation: aparicion,
                    builder: (_, _) => Row(
                      children: [
                        for (var k = 0; k < 5; k++) ...[
                          Expanded(
                            child: Transform.translate(
                              offset: Offset(
                                0,
                                -14 *
                                    (1 -
                                        Curves.bounceOut.transform(
                                          ((aparicion.value * 1.6) - k * .12)
                                              .clamp(0, 1),
                                        )),
                              ),
                              child: _Caja(
                                llena: k < llenas,
                                color: color,
                                borde: p.border,
                                alto: 18.0 + (k.isEven ? 4 : 0),
                              ),
                            ),
                          ),
                          if (k < 4) const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                  // La repisa.
                  Container(
                    height: 5,
                    margin: const EdgeInsets.only(top: 2),
                    decoration: BoxDecoration(
                      color: p.textPrimary.withValues(alpha: .7),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  AnimatedSize(
                    duration: motion(context, AppMotion.normal),
                    curve: AppMotion.out,
                    child: abierto
                        ? Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 10),
                            child: Text(switch (estado) {
                              'Disponible' =>
                                'Hay stock de $seccion. Puedes ir con confianza.',
                              'Poco stock' =>
                                'Quedan pocas unidades de $seccion. Conviene llamar antes.',
                              _ =>
                                'Sin $seccion por ahora. Revisa otros puntos de la zona.',
                            }, style: t.secondary(13)),
                          )
                        : const SizedBox(height: 10, width: double.infinity),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Caja extends StatelessWidget {
  const _Caja({
    required this.llena,
    required this.color,
    required this.borde,
    required this.alto,
  });
  final bool llena;
  final Color color, borde;
  final double alto;
  @override
  Widget build(BuildContext context) => Container(
    height: alto,
    decoration: BoxDecoration(
      color: llena ? color : Colors.transparent,
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: llena ? color : borde, width: llena ? 0 : 1.2),
      gradient: llena
          ? LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: .85), color],
            )
          : null,
    ),
  );
}

/// Toldo a rayas con borde festoneado.
class _Toldo extends CustomPainter {
  const _Toldo({required this.a, required this.b});
  final Color a, b;
  @override
  void paint(Canvas canvas, Size size) {
    const franjas = 10;
    final ancho = size.width / franjas;
    final cuerpo = size.height - 10;
    for (var i = 0; i < franjas; i++) {
      final paint = Paint()..color = i.isEven ? a : b;
      final x = i * ancho;
      canvas.drawRect(Rect.fromLTWH(x, 0, ancho + .5, cuerpo), paint);
      canvas.drawArc(
        Rect.fromLTWH(x, cuerpo - 10, ancho, 20),
        0,
        math.pi,
        true,
        paint,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(0, cuerpo - 1, size.width, 1),
      Paint()..color = Colors.black.withValues(alpha: .08),
    );
  }

  @override
  bool shouldRepaint(_Toldo old) => old.a != a || old.b != b;
}
