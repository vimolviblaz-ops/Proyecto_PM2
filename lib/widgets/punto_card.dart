import 'package:material_ui/material_ui.dart';

import '../models/punto_distribucion.dart';
import '../theme/app_theme.dart';
import 'motion.dart';
import 'brand.dart';

IconData iconoInsumo(String tipo) => switch (tipo) {
  'Garrafa GLP' => Icons.propane_tank_outlined,
  'Agua' => Icons.water_drop_outlined,
  _ => Icons.shopping_basket_outlined,
};
Color colorEstado(String estado) => switch (estado) {
  'Disponible' => AppColors.ok,
  'Poco stock' => const Color(0xFF8A5A00),
  _ => const Color(0xFFA63D3D),
};
Color fondoEstado(String estado) => switch (estado) {
  'Disponible' => AppColors.okSurface,
  'Poco stock' => const Color(0xFFF6EBD2),
  _ => const Color(0xFFF6E0DD),
};
String nombreInsumo(String tipo) => tipo == 'Otros' ? 'Abastos' : tipo;
String horaActualizacion(String fecha) {
  final date = DateTime.tryParse(fecha)?.toLocal();
  if (date == null) return 'Sin actualización';
  final day =
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  return '$day, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

class EstadoBadge extends StatelessWidget {
  const EstadoBadge(this.estado, {super.key, this.solid = false});
  final String estado;
  final bool solid;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: motionDuration(context, 220),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: solid ? Colors.white : fondoEstado(estado),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 6, color: colorEstado(estado)),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            estado,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: .3,
              color: colorEstado(estado),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Precio extends StatelessWidget {
  const _Precio(this.precio);
  final double precio;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        'Bs ${precio.toStringAsFixed(2)}',
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(3),
        ),
        child: const Text(
          'ref.',
          style: TextStyle(fontSize: 10, color: AppColors.muted),
        ),
      ),
    ],
  );
}

/// Foto cuadrada sobre fondo gris con estado y acción, al estilo de vitrina.
class _Vitrina extends StatelessWidget {
  const _Vitrina({required this.punto, required this.hero, this.note = false});
  final PuntoDistribucion punto;
  final bool hero, note;
  @override
  Widget build(BuildContext context) {
    final foto = PhotoHover(child: Foto(fotoInsumo(punto.tipoInsumo)));
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: ColoredBox(
        color: AppColors.pale,
        child: Stack(
          fit: StackFit.expand,
          children: [
            hero ? Hero(tag: 'foto-${punto.id}', child: foto) : foto,
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Align(
                alignment: Alignment.centerLeft,
                child: EstadoBadge(punto.estado, solid: true),
              ),
            ),
            if (note)
              Positioned(
                left: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  color: Colors.black.withValues(alpha: .5),
                  child: const Text(
                    'Imagen ilustrativa',
                    style: TextStyle(color: Colors.white, fontSize: 9),
                  ),
                ),
              ),
            Positioned(
              right: 8,
              bottom: 8,
              child: Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  iconoInsumo(punto.tipoInsumo),
                  size: 16,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PuntoCard extends StatelessWidget {
  const PuntoCard({super.key, required this.punto, required this.onTap});
  final PuntoDistribucion punto;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Pressable(
    child: Semantics(
      button: true,
      label: '${punto.nombre}, ${punto.estado}, zona ${punto.zona}',
      child: Material(
        color: Colors.white,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1.05,
                child: _Vitrina(punto: punto, hero: true, note: true),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 10, 2, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Caps(
                      '${nombreInsumo(punto.tipoInsumo)} · ${punto.zona}',
                      size: 9.5,
                      color: AppColors.muted,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      punto.nombre,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      punto.horario,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    _Precio(punto.precio),
                    const SizedBox(height: 4),
                    Text(
                      'Actualizado ${horaActualizacion(punto.ultimaActualizacion)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Versión compacta para carruseles horizontales (sin Hero).
class PuntoTile extends StatelessWidget {
  const PuntoTile({super.key, required this.punto, required this.onTap});
  final PuntoDistribucion punto;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '${punto.nombre}, ${punto.estado}, zona ${punto.zona}',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: _Vitrina(punto: punto, hero: false),
          ),
          const SizedBox(height: 8),
          Caps(punto.zona, size: 9.5, color: AppColors.muted),
          const SizedBox(height: 3),
          Text(
            punto.nombre,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 4),
          _Precio(punto.precio),
        ],
      ),
    ),
  );
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.title,
    required this.message,
    required this.action,
    required this.onAction,
    this.icon = Icons.search_off_rounded,
  });
  final String title, message, action;
  final VoidCallback onAction;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 12),
    padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
    decoration: BoxDecoration(
      color: AppColors.pale,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(
      children: [
        Icon(icon, size: 34, color: AppColors.ink),
        const SizedBox(height: 14),
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 18),
        OutlinedButton(onPressed: onAction, child: Text(action)),
      ],
    ),
  );
}
