import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../effects/micro.dart';

String etiquetaEstado(String estado) => switch (estado) {
  'Disponible' => 'Disponible',
  'Poco stock' => 'Pocos insumos',
  'Agotado' => 'Agotado',
  _ => 'Sin datos',
};

IconData iconoEstado(String estado) => switch (estado) {
  'Disponible' => Icons.check_circle_outline_rounded,
  'Poco stock' => Icons.error_outline_rounded,
  'Agotado' => Icons.block_rounded,
  _ => Icons.help_outline_rounded,
};

IconData iconoInsumo(String tipo) => switch (tipo) {
  'Garrafa GLP' => Icons.local_fire_department_outlined,
  'Agua' => Icons.water_drop_outlined,
  'Otros' => Icons.shopping_basket_outlined,
  _ => Icons.apps_rounded,
};

/// Píldora de estado: punto de color + texto. "Disponible" late con glow.
class StatusPill extends StatelessWidget {
  const StatusPill(
    this.estado, {
    super.key,
    this.large = false,
    this.fresh = true,
  });
  final String estado;
  final bool large;

  /// false si el último dato es antiguo: se muestra como "sin datos recientes".
  final bool fresh;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = fresh ? p.estado(estado) : p.textDisabled;
    final t = context.type;
    final size = large ? 10.0 : 8.0;
    return Semantics(
      label: 'Estado: ${etiquetaEstado(estado)}',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: large ? 14 : 10,
          vertical: large ? 8 : 5,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: p.dark ? .12 : .1),
          borderRadius: BorderRadius.circular(999),
          border: p.dark
              ? Border.all(color: color.withValues(alpha: .4))
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PulseGlow(
              color: color,
              enabled: estado == 'Disponible' && fresh,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ),
            SizedBox(width: large ? 8 : 6),
            Flexible(
              child: Text(
                t.caps(fresh ? etiquetaEstado(estado) : 'sin datos recientes'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.label(
                  color: p.dark ? color : Color.lerp(color, p.textPrimary, .35),
                  size: large ? (p.dark ? 13 : 11.5) : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
