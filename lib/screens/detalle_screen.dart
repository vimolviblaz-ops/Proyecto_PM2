import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/demo_data.dart';
import '../models/punto_distribucion.dart';
import '../theme/app_theme.dart';
import '../widgets/punto_card.dart';

class DetalleScreen extends StatefulWidget {
  const DetalleScreen({
    super.key,
    required this.punto,
    required this.favorita,
    required this.onFavorite,
    required this.onReport,
    required this.persistente,
  });
  final PuntoDistribucion punto;
  final bool favorita, persistente;
  final Future<void> Function(bool) onFavorite;
  final Future<void> Function(String) onReport;
  @override
  State<DetalleScreen> createState() => _DetalleScreenState();
}

class _DetalleScreenState extends State<DetalleScreen> {
  late bool _favorita = widget.favorita;
  bool _busy = false;
  Future<void> _favorite() async {
    setState(() => _busy = true);
    try {
      await widget.onFavorite(!_favorita);
      if (mounted) setState(() => _favorita = !_favorita);
    } catch (_) {
      if (mounted) _message('No se pudo guardar la zona. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> _reportar() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        String selected = widget.punto.estado;
        return StatefulBuilder(
          builder: (context, update) => SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '¿Cómo está el abastecimiento?',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Tu reporte se guardará ${widget.persistente ? 'en este dispositivo' : 'solo durante esta vista previa'}. No se comparte con otros vecinos.',
                    ),
                    const SizedBox(height: 20),
                    ...estados.map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.all(16),
                            side: BorderSide(
                              color: selected == s
                                  ? AppColors.green
                                  : AppColors.line,
                              width: selected == s ? 2 : 1,
                            ),
                          ),
                          onPressed: () => update(() => selected = s),
                          child: Row(
                            children: [
                              EstadoBadge(s),
                              const Spacer(),
                              if (selected == s) const Icon(Icons.check_circle),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, selected),
                      child: const Text('Guardar reporte'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    if (result == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.onReport(result);
      if (mounted) {
        setState(() {});
        _message('Reporte guardado en este dispositivo');
      }
    } catch (_) {
      if (mounted) _message('No se pudo guardar el reporte. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.punto;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del punto'),
        actions: [
          IconButton(
            tooltip: _favorita
                ? 'Quitar zona favorita'
                : 'Guardar zona favorita',
            onPressed: _busy ? null : _favorite,
            icon: Icon(
              _favorita
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Container(
                height: 190,
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -15,
                      top: -40,
                      child: Icon(
                        iconoInsumo(p.tipoInsumo),
                        size: 235,
                        color: Colors.white.withValues(alpha: .06),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(26),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.lime,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              iconoInsumo(p.tipoInsumo),
                              size: 34,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            p.tipoInsumo,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  EstadoBadge(p.estado),
                  Text(
                    'Zona ${p.zona}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(p.nombre, style: Theme.of(context).textTheme.headlineLarge),
              const SizedBox(height: 8),
              Text(
                'Actualizado ${horaActualizacion(p.ultimaActualizacion)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Precio referencial'),
                    const SizedBox(height: 4),
                    Text(
                      'Bs ${p.precio.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      p.tipoInsumo == 'Garrafa GLP'
                          ? 'Garrafa de 10 kg'
                          : p.tipoInsumo == 'Agua'
                          ? 'Bidón de 20 litros'
                          : 'Paquete de insumos básicos',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Divider(height: 32),
                    _info(Icons.location_on_outlined, 'Dirección', p.direccion),
                    _info(
                      Icons.schedule_rounded,
                      'Horario de atención',
                      p.horario,
                    ),
                    _info(
                      Icons.phone_outlined,
                      'Teléfono de ejemplo',
                      p.telefono,
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: p.telefono),
                        );
                        if (mounted) _message('Teléfono copiado');
                      },
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      label: const Text('Copiar teléfono'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _busy ? null : _reportar,
                icon: const Icon(Icons.edit_note_rounded),
                label: Text(_busy ? 'Guardando…' : 'Reportar disponibilidad'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy ? null : _favorite,
                icon: Icon(
                  _favorita
                      ? Icons.bookmark_added_outlined
                      : Icons.bookmark_add_outlined,
                ),
                label: Text(
                  _favorita ? 'Zona guardada' : 'Guardar zona ${p.zona}',
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Datos de demostración. Las direcciones, teléfonos y precios son ejemplos; confirma la disponibilidad antes de salir.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _info(IconData icon, String title, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.green, size: 22),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.bodySmall),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    ),
  );
}
