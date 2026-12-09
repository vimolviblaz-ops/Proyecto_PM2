import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/demo_data.dart';
import '../models/punto_distribucion.dart';
import '../theme/app_theme.dart';
import '../widgets/punto_card.dart';
import '../widgets/motion.dart';
import '../widgets/brand.dart';

class DetalleScreen extends StatefulWidget {
  const DetalleScreen({
    super.key,
    required this.punto,
    required this.favorita,
    required this.onFavorite,
    required this.onReport,
    required this.persistente,
    this.compartido = false,
    this.beforeWrite,
    this.puedeEditar,
    this.onEdit,
    this.onDelete,
  });
  final PuntoDistribucion punto;
  final bool favorita, persistente;
  final bool compartido;
  final Future<bool> Function()? beforeWrite;
  final bool Function()? puedeEditar;
  final Future<void> Function()? onEdit, onDelete;
  final Future<void> Function(bool) onFavorite;
  final Future<void> Function(String) onReport;
  @override
  State<DetalleScreen> createState() => _DetalleScreenState();
}

class _DetalleScreenState extends State<DetalleScreen> {
  late bool _favorita = widget.favorita;
  bool _busy = false;
  Future<void> _favorite() async {
    if (widget.beforeWrite != null && !await widget.beforeWrite!()) return;
    if (!mounted) return;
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

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _reportar() async {
    if (widget.beforeWrite != null && !await widget.beforeWrite!()) return;
    if (!mounted) return;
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
                      widget.compartido
                          ? 'Tu reporte actualizará la disponibilidad que ven otros usuarios del servicio. Registra solo lo que hayas podido confirmar.'
                          : 'Tu reporte se guardará ${widget.persistente ? 'en este dispositivo' : 'solo durante esta vista previa'}. No se comparte con otros vecinos.',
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
                                  ? AppColors.ink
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
        _message(
          widget.compartido
              ? 'Reporte compartido con el servicio'
              : 'Reporte guardado en este dispositivo',
        );
      }
    } catch (_) {
      if (mounted) _message('No se pudo guardar el reporte. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit() async {
    setState(() => _busy = true);
    try {
      await widget.onEdit!();
    } catch (_) {
      if (mounted) _message('No se pudo editar el punto. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Retirar este punto?'),
        content: const Text(
          'Dejará de aparecer en el catálogo. Los reportes anteriores se conservarán en el historial.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Retirar punto'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.onDelete!();
    } catch (_) {
      if (mounted) _message('No se pudo retirar el punto. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.punto;
    final presentacion = widget.compartido
        ? 'Confirma presentación y precio'
        : p.tipoInsumo == 'Garrafa GLP'
        ? 'Garrafa de 10 kg'
        : p.tipoInsumo == 'Agua'
        ? 'Bidón de 20 litros'
        : 'Paquete de insumos básicos';
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.pale,
        title: const Text('Detalle del punto'),
        actions: [
          if (widget.onEdit != null && (widget.puedeEditar?.call() ?? false))
            IconButton(
              tooltip: 'Editar punto',
              onPressed: _busy ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
          IconButton(
            tooltip: _favorita
                ? 'Quitar zona favorita'
                : 'Guardar zona favorita',
            onPressed: _busy ? null : _favorite,
            icon: AnimatedSwitcher(
              duration: motionDuration(context, 200),
              child: Icon(
                key: ValueKey(_favorita),
                _favorita ? Icons.star_rounded : Icons.star_outline_rounded,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Copiar información del punto',
            onPressed: () => _copiarInfo(p),
            icon: const Icon(Icons.ios_share_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      bottomNavigationBar: _barraInferior(p),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              ColoredBox(
                color: AppColors.pale,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                  child: AspectRatio(
                    aspectRatio: 1.45,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Hero(
                            tag: 'foto-${p.id}',
                            child: Foto(fotoInsumo(p.tipoInsumo)),
                          ),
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
                                'Fotografía ilustrativa',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Caps(
                            'Zona ${p.zona}',
                            size: 10.5,
                            color: AppColors.muted,
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 15,
                          color: AppColors.muted,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p.nombre,
                      style: Theme.of(context).textTheme.headlineSmall!
                          .copyWith(fontSize: 21),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      presentacion,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Bs ${p.precio.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          alignment: Alignment.center,
                          color: AppColors.ink,
                          child: Icon(
                            iconoInsumo(p.tipoInsumo),
                            size: 10,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'Precio referencial aportado al catálogo',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (DateTime.tryParse(p.ultimaActualizacion)
                        case final fecha?
                        when DateTime.now().difference(fecha).inHours >= 24)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _caja(
                          child: const Text(
                            'Información de hace más de 24 horas. Confirma la disponibilidad antes de salir.',
                            style: TextStyle(
                              color: Color(0xFF8A5A00),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    _caja(
                      child: Row(
                        children: [
                          const Expanded(
                            child: Caps(
                              'Confirma antes de salir',
                              size: 9.5,
                              color: AppColors.muted,
                            ),
                          ),
                          Icon(
                            Icons.info_rounded,
                            size: 16,
                            color: AppColors.muted.withValues(alpha: .7),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _caja(
                      child: Row(
                        children: [
                          Icon(
                            _favorita
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Caps(
                                  _favorita
                                      ? 'Zona guardada'
                                      : 'Guardar zona ${p.zona}',
                                  size: 10.5,
                                  underline: true,
                                ),
                                const SizedBox(height: 3),
                                const Text(
                                  'Ten sus puntos siempre a mano.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          PillButton(
                            label: _favorita ? 'Guardada' : 'Guardar',
                            icon: _favorita
                                ? Icons.check_rounded
                                : Icons.add_rounded,
                            filled: _favorita,
                            onPressed: _busy ? null : _favorite,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _etiqueta(nombreInsumo(p.tipoInsumo)),
                        _etiqueta(p.zona),
                        if (!widget.compartido) _etiqueta('Datos de ejemplo'),
                      ],
                    ),
                    const SizedBox(height: 26),
                    const Caps('Información', size: 12),
                    const SizedBox(height: 6),
                    _info(Icons.location_on_outlined, 'Dirección', p.direccion),
                    _info(
                      Icons.schedule_rounded,
                      'Horario de atención',
                      p.horario,
                    ),
                    _info(
                      Icons.phone_outlined,
                      widget.compartido
                          ? 'Teléfono de contacto'
                          : 'Teléfono de ejemplo',
                      p.telefono,
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => _copiarInfo(p),
                        icon: const Icon(Icons.content_copy_rounded, size: 15),
                        label: const Text('Copiar información del punto'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (widget.onDelete != null &&
                        (widget.puedeEditar?.call() ?? false))
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _busy ? null : _delete,
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFA63D3D),
                          ),
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Retirar punto del catálogo'),
                        ),
                      ),
                    Text(
                      widget.compartido
                          ? 'Información aportada por usuarios, sin verificación oficial. Confirma la disponibilidad antes de salir.'
                          : 'Datos de demostración. Las direcciones, teléfonos y precios son ejemplos; confirma la disponibilidad antes de salir.',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copiarInfo(PuntoDistribucion p) async {
    await Clipboard.setData(
      ClipboardData(
        text:
            '${p.nombre}\nZona ${p.zona}\n${p.direccion}\n${p.horario}\n'
            '${p.tipoInsumo}: ${p.estado}\nBs ${p.precio.toStringAsFixed(2)} (referencial)\n'
            'Actualizado ${horaActualizacion(p.ultimaActualizacion)}\n'
            '${widget.compartido ? 'AbastoZona · Información aportada por usuarios.' : 'AbastoZona · Datos ficticios de demostración.'}',
      ),
    );
    if (mounted) _message('Información del punto copiada');
  }

  /// Franja de disponibilidad + acciones fijas, como la barra de compra.
  Widget _barraInferior(PuntoDistribucion p) => Material(
    color: Colors.white,
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedContainer(
            duration: motionDuration(context, 220),
            color: fondoEstado(p.estado),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.schedule_rounded,
                  size: 13,
                  color: colorEstado(p.estado),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Caps(
                    '${p.estado} · ${horaActualizacion(p.ultimaActualizacion)}',
                    size: 9.5,
                    color: colorEstado(p.estado),
                  ),
                ),
              ],
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 52,
                      height: 52,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          side: const BorderSide(color: AppColors.line),
                        ),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: p.telefono),
                          );
                          if (mounted) _message('Teléfono copiado');
                        },
                        child: const Tooltip(
                          message: 'Copiar teléfono',
                          child: Icon(Icons.phone_outlined, size: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _busy ? null : _reportar,
                        child: Text(
                          _busy ? 'GUARDANDO…' : 'REPORTAR DISPONIBILIDAD',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _caja({required Widget child}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(4),
    ),
    child: child,
  );

  Widget _etiqueta(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.pale,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(text, style: const TextStyle(fontSize: 11)),
  );

  Widget _info(IconData icon, String title, String value) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.line)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.ink, size: 19),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Caps(title, size: 9.5, color: AppColors.muted),
              const SizedBox(height: 3),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    ),
  );
}
