import 'package:material_ui/material_ui.dart';

import '../models/punto_distribucion.dart';
import '../theme/app_theme.dart';

IconData iconoInsumo(String tipo) => switch (tipo) {
  'Garrafa GLP' => Icons.propane_tank_outlined,
  'Agua' => Icons.water_drop_outlined,
  _ => Icons.shopping_basket_outlined,
};
Color colorEstado(String estado) => switch (estado) {
  'Disponible' => const Color(0xFF247348),
  'Poco stock' => const Color(0xFF946000),
  _ => const Color(0xFFAD4141),
};
String horaActualizacion(String fecha) {
  final date = DateTime.tryParse(fecha)?.toLocal();
  if (date == null) return 'Sin actualización';
  final day =
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  return '$day, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

class EstadoBadge extends StatelessWidget {
  const EstadoBadge(this.estado, {super.key});
  final String estado;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: colorEstado(estado).withValues(alpha: .09),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 7, color: colorEstado(estado)),
        const SizedBox(width: 6),
        Text(
          estado,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: colorEstado(estado),
          ),
        ),
      ],
    ),
  );
}

class PuntoCard extends StatelessWidget {
  const PuntoCard({super.key, required this.punto, required this.onTap});
  final PuntoDistribucion punto;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final agua = punto.tipoInsumo == 'Agua';
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: agua
                          ? const Color(0xFFE8F2FC)
                          : const Color(0xFFF0F4DC),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      iconoInsumo(punto.tipoInsumo),
                      color: agua ? const Color(0xFF3B77AD) : AppColors.green,
                      size: 29,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      punto.tipoInsumo,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  EstadoBadge(punto.estado),
                ],
              ),
              const SizedBox(height: 15),
              Text(
                punto.nombre,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      punto.zona,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1, color: AppColors.line),
              ),
              Row(
                children: [
                  Text(
                    'Bs ${punto.precio.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'referencial',
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: AppColors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                'Actualizado ${horaActualizacion(punto.ultimaActualizacion)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 16),
    child: Column(
      children: [
        Icon(icon, size: 48, color: AppColors.green),
        const SizedBox(height: 16),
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
        const SizedBox(height: 16),
        OutlinedButton(onPressed: onAction, child: Text(action)),
      ],
    ),
  );
}
