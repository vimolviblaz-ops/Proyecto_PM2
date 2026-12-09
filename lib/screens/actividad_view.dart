import 'package:material_ui/material_ui.dart';

import '../models/reporte.dart';
import '../theme/app_theme.dart';
import '../widgets/motion.dart';
import '../widgets/punto_card.dart';

class ActividadView extends StatelessWidget {
  const ActividadView({
    super.key,
    required this.reportes,
    required this.onExplore,
    required this.onOpen,
    this.compartido = false,
  });
  final List<Reporte> reportes;
  final VoidCallback onExplore;
  final void Function(int) onOpen;
  final bool compartido;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Tu aporte cuenta.',
        style: Theme.of(context).textTheme.headlineLarge,
      ),
      const SizedBox(height: 10),
      Text(
        compartido
            ? 'Tu historial de reportes se conserva en tu cuenta. La disponibilidad que reportas es visible en el catálogo compartido.'
            : 'Aquí encuentras los reportes que realizaste. Son registros personales de este dispositivo.',
        style: const TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 24),
      if (reportes.isEmpty)
        EmptyView(
          title: 'Aún no tienes reportes',
          message:
              'Abre un punto y registra la disponibilidad que encontraste.',
          action: 'Explorar puntos',
          onAction: onExplore,
          icon: Icons.edit_note_rounded,
        )
      else ...[
        Text(
          '${reportes.length} ${reportes.length == 1 ? 'reporte guardado' : 'reportes guardados'}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        ...reportes.indexed.map(
          (entry) => Reveal(
            index: entry.$1,
            child: Card(
              margin: const EdgeInsets.only(bottom: 10),
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
                side: const BorderSide(color: AppColors.line),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.pale,
                  foregroundColor: AppColors.ink,
                  child: Icon(Icons.history_rounded),
                ),
                title: Text(entry.$2.nombre),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${entry.$2.zona} · ${horaActualizacion(entry.$2.fecha.toIso8601String())}',
                      ),
                      const SizedBox(height: 8),
                      EstadoBadge(entry.$2.estado),
                    ],
                  ),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => onOpen(entry.$2.puntoId),
              ),
            ),
          ),
        ),
      ],
      const SizedBox(height: 24),
      _Ayuda(compartido: compartido),
    ],
  );
}

class _Ayuda extends StatelessWidget {
  const _Ayuda({required this.compartido});
  final bool compartido;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: AppColors.line),
    ),
    child: Column(
      children: [
        const ListTile(
          leading: Icon(Icons.help_outline_rounded),
          title: Text('Antes de salir'),
        ),
        ExpansionTile(
          title: const Text('¿La disponibilidad es en tiempo real?'),
          childrenPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          children: [
            Text(
              compartido
                  ? 'Los puntos y estados son aportados por los usuarios. Desliza el catálogo para consultar cambios. No es información verificada por una autoridad: confirma antes de desplazarte.'
                  : 'Esta versión utiliza ocho puntos ficticios. Los precios, teléfonos y estados son ejemplos. Confirma la información de un establecimiento real antes de desplazarte.',
            ),
          ],
        ),
        const ExpansionTile(
          title: Text('¿Qué significa cada estado?'),
          childrenPadding: EdgeInsets.fromLTRB(24, 0, 24, 20),
          children: [
            Text(
              'Disponible: el registro indica existencias. Poco stock: disponibilidad limitada. Agotado: sin existencias registradas. La fecha indica cuándo se actualizó el dato; puede haber cambiado desde entonces.',
            ),
          ],
        ),
        ExpansionTile(
          title: const Text('¿Quién puede ver mis reportes?'),
          childrenPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          children: [
            Text(
              compartido
                  ? 'Los cambios de disponibilidad se comparten en el catálogo. Tu historial y zonas favoritas pertenecen a tu cuenta. Puedes acceder desde otro dispositivo iniciando sesión en el mismo servicio.'
                  : 'Se guardan localmente y no se envían a otras personas. La app móvil conserva los registros sin conexión. La vista previa web conserva los cambios durante la sesión.',
            ),
          ],
        ),
      ],
    ),
  );
}
