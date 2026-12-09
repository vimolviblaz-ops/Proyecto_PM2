import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/punto_distribucion.dart';
import '../../theme/app_theme.dart';
import '../common/status_pill.dart';
import 'escena_bodega.dart';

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

class _MiniBodegaState extends State<MiniBodega> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  // Vida de la escena: la vendedora respira y saluda, la lámpara titila y
  // el polvo flota en la luz.
  late final AnimationController _vida = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );
  String? _abierta;
  Offset _inclinacion = Offset.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_c.isAnimating && _c.value == 0) {
      if (reducirMovimiento(context)) {
        _c.value = 1;
      } else {
        _c.forward();
        _vida.repeat();
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _vida.dispose();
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
    final letrero = _tramo(.35, .55);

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
            // La tienda en 3D: se abre la puerta, se enciende la lámpara,
            // la vendedora saluda y los productos caen a sus repisas. Con el
            // mouse encima la escena gira un poco, como mirarla de costado.
            MouseRegion(
              onHover: (ev) {
                final box = context.findRenderObject() as RenderBox?;
                if (box == null || !box.hasSize) return;
                setState(
                  () => _inclinacion = Offset(
                    ev.localPosition.dx / box.size.width - .5,
                    ev.localPosition.dy / 240 - .5,
                  ),
                );
              },
              onExit: (_) => setState(() => _inclinacion = Offset.zero),
              child: AnimatedBuilder(
                animation: Listenable.merge([_c, _vida]),
                builder: (context, child) {
                  final e = Curves.easeOutCubic.transform(_c.value);
                  final vaiven = math.sin(_vida.value * 2 * math.pi) * .025;
                  final m = Matrix4.identity()
                    ..setEntry(3, 2, .0011)
                    ..rotateX(-.06 * (1 - e) + _inclinacion.dy * .12)
                    ..rotateY(vaiven + _inclinacion.dx * .16)
                    ..scaleByDouble(.9 + .1 * e, .9 + .1 * e, 1, 1);
                  return Transform(
                    alignment: Alignment.center,
                    transform: m,
                    child: child,
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(Space.rCard - 4),
                        child: LayoutBuilder(
                          builder: (context, c) => SizedBox(
                            width: double.infinity,
                            height: c.maxWidth * 225 / 400,
                            child: CustomPaint(
                              painter: EscenaBodegaPainter(
                                secciones: secciones,
                                entrada: _c,
                                vida: _vida,
                                oscuro: p.dark,
                                acento: p.accent,
                                colorEstado: p.estado,
                              ),
                            ),
                          ),
                        ),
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
                              (.5 + i * .08).clamp(0, .85),
                              (.75 + i * .06).clamp(0, 1),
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
                              child: SizedBox(
                                height: 34,
                                child: CustomPaint(
                                  painter: ProductoPainter(
                                    seccion: seccion,
                                    lleno: k < llenas,
                                    hueco: p.border,
                                  ),
                                ),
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
                    height: 7,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFC79A6B),
                          Color(0xFF8A5E3B),
                          Color(0xFF5A3A22),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .25),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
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
