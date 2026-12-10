import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../database/http_abasto_repository.dart';
import '../main.dart';
import '../models/punto_distribucion.dart';
import '../models/reporte.dart';
import '../services/cloudinary_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_field.dart';
import '../widgets/common/highlight_title.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/status_pill.dart';
import '../widgets/common/sticker.dart';
import '../widgets/effects/staggered_entrance.dart';

IconData _iconoDetalle(String d) => switch (d) {
  'Hay fila' => Icons.groups_outlined,
  'Llegó camión' => Icons.local_shipping_outlined,
  'Precio subió' => Icons.trending_up_rounded,
  'Precio normal' => Icons.price_check_rounded,
  'Solo efectivo' => Icons.payments_outlined,
  'Entrega a domicilio' => Icons.delivery_dining_outlined,
  'Cambió horario' => Icons.schedule_outlined,
  _ => Icons.bolt_outlined,
};

/// Reportar el estado de un punto en tres pasos: estado general, detalles
/// y comentario, foto de evidencia (Cloudinary) y confirmación.
class ReportarScreen extends StatefulWidget {
  const ReportarScreen({super.key, required this.punto, this.cloudinary});
  final PuntoDistribucion punto;

  /// Servicio de fotos; si no se pasa, usa el configurado al compilar.
  final CloudinaryService? cloudinary;
  @override
  State<ReportarScreen> createState() => _ReportarScreenState();
}

class _ReportarScreenState extends State<ReportarScreen> {
  int _paso = 1;
  String? _estado;
  final _detalles = <String>{};
  final _comentario = TextEditingController();
  bool _busy = false;
  ResultadoReporte? _resultado;
  String? _error;

  // Foto de evidencia (opcional): se sube a Cloudinary al enviar.
  late final CloudinaryService _cloudinary =
      widget.cloudinary ?? CloudinaryService();
  Uint8List? _foto;
  String _fotoNombre = 'reporte.jpg';
  bool _subiendoFoto = false;

  @override
  void dispose() {
    _comentario.dispose();
    if (widget.cloudinary == null) _cloudinary.close();
    super.dispose();
  }

  Future<void> _elegirFoto(ImageSource origen) async {
    try {
      final archivo = await ImagePicker().pickImage(
        source: origen,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (archivo == null) return;
      final bytes = await archivo.readAsBytes();
      if (!mounted) return;
      setState(() {
        _foto = bytes;
        _fotoNombre = archivo.name.isEmpty ? 'reporte.jpg' : archivo.name;
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo abrir la foto.');
    }
  }

  void _ir(int paso) {
    HapticFeedback.lightImpact();
    setState(() {
      _paso = paso;
      _error = null;
    });
  }

  Future<void> _enviar() async {
    final state = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      var foto = '';
      if (_foto != null) {
        setState(() => _subiendoFoto = true);
        try {
          foto = await _cloudinary.subirImagen(_foto!, nombre: _fotoNombre);
        } finally {
          if (mounted) setState(() => _subiendoFoto = false);
        }
      }
      if (!mounted) return;
      final r = await state.reportar(
        widget.punto,
        _estado!,
        DetalleReporte(
          comentario: _comentario.text.trim(),
          detalles: _detalles.toList(),
          foto: foto,
        ),
      );
      HapticFeedback.lightImpact();
      if (!mounted) return;
      final espera = motion(context, const Duration(milliseconds: 1500));
      setState(() => _resultado = r);
      await Future.delayed(espera);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } on CloudinaryException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'No se pudo guardar el reporte.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final titulos = [
      ('¿Cómo está el punto ahora?', 'ahora'),
      ('¿Qué más viste?', 'viste'),
      ('Confirma tu reporte', 'reporte'),
    ];
    final (titulo, resaltado) = titulos[_paso - 1];
    return PopScope(
      canPop: _paso == 1 && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy && _resultado == null) _ir(_paso - 1);
      },
      child: Scaffold(
        body: AppBackground(
          child: SafeArea(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(Space.screen),
                        children: [
                          MaxWidth(
                            width: 620,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ScreenHeader(
                                  title: titulo,
                                  step: _paso,
                                  totalSteps: 3,
                                  leading: IconButton(
                                    tooltip: 'Volver',
                                    icon: const Icon(Icons.arrow_back_rounded),
                                    onPressed: _busy
                                        ? null
                                        : () => _paso == 1
                                              ? Navigator.maybePop(context)
                                              : _ir(_paso - 1),
                                  ),
                                  titleWidget: AnimatedSwitcher(
                                    duration: motion(context, AppMotion.route),
                                    child: Align(
                                      key: ValueKey(_paso),
                                      alignment: Alignment.centerLeft,
                                      child: Semantics(
                                        header: true,
                                        child: HighlightTitle(
                                          titulo,
                                          highlight: resaltado,
                                        ),
                                      ),
                                    ),
                                  ),
                                  subtitle: Text(
                                    t.caps(
                                      '${widget.punto.nombre} · ${widget.punto.zona}',
                                    ),
                                    style: t.label(color: p.accent),
                                  ),
                                ),
                                const SizedBox(height: Space.xl),
                                AnimatedSwitcher(
                                  duration: motion(context, AppMotion.normal),
                                  child: KeyedSubtree(
                                    key: ValueKey(_paso),
                                    child: switch (_paso) {
                                      1 => _paso1(),
                                      2 => _paso2(),
                                      _ => _paso3(),
                                    },
                                  ),
                                ),
                                if (_error != null) ...[
                                  const SizedBox(height: Space.m),
                                  Text(
                                    _error!,
                                    style: t
                                        .secondary(13)
                                        .copyWith(color: p.accentStrong),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.screen,
                        0,
                        Space.screen,
                        Space.l,
                      ),
                      child: MaxWidth(
                        width: 620,
                        child: AppButton(
                          label: _paso < 3
                              ? 'Continuar'
                              : _subiendoFoto
                              ? 'Subiendo foto…'
                              : 'Enviar reporte',
                          icon: _paso < 3 ? null : Icons.send_rounded,
                          busy: _busy,
                          onPressed: _estado == null || _resultado != null
                              ? null
                              : () => _paso < 3 ? _ir(_paso + 1) : _enviar(),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_resultado != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ColoredBox(
                        color: p.background.withValues(alpha: .6),
                        child: Center(
                          child: _resultado == ResultadoReporte.enviado
                              ? const Sticker('¡Gracias!', size: 48)
                              : Sticker(
                                  'Se enviará al conectarte',
                                  color: p.textSecondary,
                                  size: 30,
                                ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _paso1() {
    final p = context.palette;
    final t = context.type;
    return Column(
      children: [
        for (final (i, e) in estados.indexed)
          Reveal(
            index: i,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _OpcionEstado(
                estado: e,
                selected: _estado == e,
                dimmed: _estado != null && _estado != e,
                descripcion: switch (e) {
                  'Disponible' => 'Hay stock y están atendiendo',
                  'Poco stock' => 'Quedan pocas unidades',
                  _ => 'No hay o el punto está cerrado',
                },
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _estado = e);
                },
              ),
            ),
          ),
        const SizedBox(height: 4),
        Text(
          'Tu reporte actualiza el estado del punto para todos los que lo consulten en este ${AppScope.read(context).esComunidad ? 'servicio' : 'dispositivo'}.',
          style: t.secondary(13).copyWith(color: p.textSecondary),
        ),
      ],
    );
  }

  Widget _paso2() {
    final p = context.palette;
    final t = context.type;
    final color = p.estado(_estado!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Toca lo que viste (opcional)',
                style: t.secondary(14),
              ),
            ),
            Text(
              '${_detalles.length}/${detallesReporte.length}',
              style: t.mono(14, 700).copyWith(color: p.accent),
            ),
          ],
        ),
        const SizedBox(height: Space.xl),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth > 480 ? 4 : 3;
            final w = (c.maxWidth - 12 * (cols - 1)) / cols;
            return Wrap(
              spacing: 12,
              runSpacing: 18,
              children: [
                for (final (i, d) in detallesReporte.indexed)
                  SizedBox(
                    width: w,
                    child: Reveal(
                      index: i,
                      child: _Agente(
                        label: d,
                        icon: _iconoDetalle(d),
                        on: _detalles.contains(d),
                        color: color,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(
                            () => _detalles.contains(d)
                                ? _detalles.remove(d)
                                : _detalles.add(d),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  /// Foto opcional que acompaña el reporte (por ejemplo, la fila o el
  /// letrero de «No hay gas»). Se guarda en Cloudinary.
  Widget _seccionFoto() {
    final p = context.palette;
    final t = context.type;
    if (!_cloudinary.configurado) {
      return Text(
        'Las fotos de evidencia no están activadas en esta versión.',
        style: t.secondary(12.5),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Foto de evidencia (opcional)'),
        if (_foto != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(Space.rCard),
            child: Image.memory(
              _foto!,
              height: 180,
              fit: BoxFit.cover,
              semanticLabel: 'Foto elegida para el reporte',
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _busy ? null : () => setState(() => _foto = null),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Quitar foto'),
            ),
          ),
        ] else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              AppButton(
                label: 'Tomar foto',
                icon: Icons.photo_camera_outlined,
                secondary: true,
                expand: false,
                onPressed: _busy ? null : () => _elegirFoto(ImageSource.camera),
              ),
              AppButton(
                label: 'Elegir de la galería',
                icon: Icons.photo_library_outlined,
                secondary: true,
                expand: false,
                onPressed: _busy
                    ? null
                    : () => _elegirFoto(ImageSource.gallery),
              ),
            ],
          ),
        const SizedBox(height: 6),
        Text(
          'Se sube a Cloudinary y la ven los vecinos en el detalle del punto. '
          'Necesita conexión.',
          style: t.secondary(12).copyWith(color: p.textSecondary),
        ),
      ],
    );
  }

  Widget _paso3() {
    final p = context.palette;
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Reveal(
          child: AppField(
            label: 'Comentario (opcional)',
            controller: _comentario,
            hint: 'Ej.: Llegó el camión a las 10, hay fila corta.',
            maxLines: 3,
          ),
        ),
        const SizedBox(height: Space.xl),
        Reveal(index: 1, child: _seccionFoto()),
        const SizedBox(height: Space.xl),
        Reveal(
          index: 2,
          child: Container(
            padding: const EdgeInsets.all(Space.l),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(Space.rCard),
              boxShadow: p.cardShadow,
              border: p.dark ? Border.all(color: p.border) : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('Resumen'),
                StatusPill(_estado!, large: true),
                const SizedBox(height: 12),
                Text(
                  _detalles.isEmpty
                      ? 'Sin detalles adicionales'
                      : _detalles.join(' · '),
                  style: t.body(14),
                ),
                if (_foto != null) ...[
                  const SizedBox(height: 4),
                  Text('Con foto de evidencia', style: t.body(14)),
                ],
                const SizedBox(height: 8),
                Text(
                  AppScope.read(context).esComunidad
                      ? 'Se comparte con la comunidad. Sin conexión queda en cola y se envía al reconectar.'
                      : 'Se guarda en este dispositivo (SQLite).',
                  style: t.secondary(12.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _OpcionEstado extends StatelessWidget {
  const _OpcionEstado({
    required this.estado,
    required this.selected,
    required this.dimmed,
    required this.descripcion,
    required this.onTap,
  });
  final String estado, descripcion;
  final bool selected, dimmed;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final color = p.estado(estado);
    final dur = motion(context, AppMotion.normal);
    return Semantics(
      button: true,
      selected: selected,
      label: '${etiquetaEstado(estado)}. $descripcion',
      excludeSemantics: true,
      child: AnimatedOpacity(
        opacity: dimmed ? .5 : 1,
        duration: dur,
        child: AnimatedScale(
          scale: selected ? 1.03 : 1,
          duration: dur,
          curve: AppMotion.back,
          child: AnimatedContainer(
            duration: dur,
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(Space.rCard),
              border: Border.all(
                color: selected ? color : p.border,
                width: selected ? 2 : 1,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: .3),
                        blurRadius: 18,
                      ),
                    ]
                  : p.cardShadow,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(Space.rCard),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.all(Space.l + 2),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: .14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(iconoEstado(estado), color: color),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              etiquetaEstado(estado),
                              style: t.cardTitle(19),
                            ),
                            const SizedBox(height: 2),
                            Text(descripcion, style: t.secondary(13)),
                          ],
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: dur,
                        child: selected
                            ? Icon(
                                Icons.check_circle_rounded,
                                key: const ValueKey(1),
                                color: color,
                              )
                            : const SizedBox(key: ValueKey(0), width: 24),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Círculo seleccionable estilo "equipo de agentes".
class _Agente extends StatelessWidget {
  const _Agente({
    required this.label,
    required this.icon,
    required this.on,
    required this.color,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool on;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final dur = motion(context, AppMotion.normal);
    return Semantics(
      button: true,
      selected: on,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            AnimatedScale(
              scale: on ? 1.08 : 1,
              duration: dur,
              curve: AppMotion.back,
              child: AnimatedContainer(
                duration: dur,
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on ? color.withValues(alpha: .16) : p.surfaceMuted,
                  border: Border.all(
                    color: on ? color : p.border,
                    width: on ? 2 : 1,
                  ),
                  boxShadow: on
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: .35),
                            blurRadius: 16,
                          ),
                        ]
                      : null,
                ),
                child: AnimatedOpacity(
                  duration: dur,
                  opacity: on ? 1 : .5,
                  child: Icon(icon, color: on ? color : p.textSecondary),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: t
                  .secondary(12)
                  .copyWith(color: on ? p.textPrimary : p.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
