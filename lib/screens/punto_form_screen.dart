import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../database/http_abasto_repository.dart';
import '../main.dart';
import '../models/punto_distribucion.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/highlight_title.dart';

class PuntoFormScreen extends StatefulWidget {
  const PuntoFormScreen({super.key, this.punto});
  final PuntoDistribucion? punto;
  @override
  State<PuntoFormScreen> createState() => _PuntoFormScreenState();
}

class _PuntoFormScreenState extends State<PuntoFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.punto?.nombre),
      _direccion = TextEditingController(text: widget.punto?.direccion),
      _telefono = TextEditingController(text: widget.punto?.telefono),
      _precio = TextEditingController(
        text: widget.punto?.precio.toStringAsFixed(2),
      ),
      _horario = TextEditingController(text: widget.punto?.horario);
  late String _zona = widget.punto?.zona ?? zonas[1],
      _tipo = widget.punto?.tipoInsumo ?? tipos[1],
      _estado = widget.punto?.estado ?? estados.first;
  late final Map<String, String> _inventario = Map.of(
    widget.punto?.inventario ?? const {},
  );
  bool _busy = false;
  String? _error;

  String get _principal => switch (_tipo) {
    'Garrafa GLP' => 'Gas GLP',
    'Agua' => 'Agua',
    _ => 'Alimentos',
  };
  @override
  void dispose() {
    for (final c in [_nombre, _direccion, _telefono, _precio, _horario]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? value, int min) => (value?.trim().length ?? 0) < min
      ? 'Escribe al menos $min caracteres.'
      : null;
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await AppScope.read(context).guardarPunto(
        PuntoDistribucion(
            id: widget.punto?.id,
            nombre: _nombre.text.trim(),
            zona: _zona,
            tipoInsumo: _tipo,
            estado: _estado,
            precio: double.parse(_precio.text.trim().replaceAll(',', '.')),
            horario: _horario.text.trim(),
            direccion: _direccion.text.trim(),
            telefono: _telefono.text.trim(),
            ultimaActualizacion:
                widget.punto?.ultimaActualizacion ??
                DateTime.now().toIso8601String(),
            inventario: Map.of(_inventario),
            latitud: widget.punto?.latitud,
            longitud: widget.punto?.longitud,
          )
          ..propietarioId = widget.punto?.propietarioId
          ..verificado = widget.punto?.verificado ?? false,
      );
      if (mounted) Navigator.pop(context, saved);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'No se pudo guardar el punto. Intenta de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          AppScope.of(context).esNegocio
              ? (widget.punto == null
                    ? 'Registrar mi tienda'
                    : 'Editar mi tienda')
              : (widget.punto == null ? 'Registrar un punto' : 'Editar punto'),
        ),
      ),
      body: AppBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  HighlightTitle(
                    widget.punto == null
                        ? 'Acerca lo esencial a tu barrio'
                        : 'Mantén la información al día',
                    highlight: widget.punto == null ? 'tu barrio' : 'al día',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppScope.read(context).esComunidad
                        ? 'Registra información que tengas autorización para publicar. El punto será visible para los usuarios del servicio.'
                        : 'Como administrador, el punto queda en el catálogo de este dispositivo y aparece en la lista y el mapa de su zona.',
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _nombre,
                    enabled: !_busy,
                    maxLength: 100,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del establecimiento',
                    ),
                    validator: (v) => _required(v, 3),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _zona,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Zona'),
                    items: zonas
                        .skip(1)
                        .map((z) => DropdownMenuItem(value: z, child: Text(z)))
                        .toList(),
                    onChanged: _busy ? null : (v) => setState(() => _zona = v!),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _tipo,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Insumo'),
                    items: tipos
                        .skip(1)
                        .map((z) => DropdownMenuItem(value: z, child: Text(z)))
                        .toList(),
                    onChanged: _busy ? null : (v) => setState(() => _tipo = v!),
                  ),
                  const SizedBox(height: 16),
                  if (widget.punto == null) ...[
                    DropdownButtonFormField<String>(
                      initialValue: _estado,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Disponibilidad inicial',
                      ),
                      items: estados
                          .map(
                            (z) => DropdownMenuItem(value: z, child: Text(z)),
                          )
                          .toList(),
                      onChanged: _busy
                          ? null
                          : (v) => setState(() => _estado = v!),
                    ),
                    const SizedBox(height: 16),
                  ] else ...[
                    const Text(
                      'La disponibilidad se actualiza desde «Reportar disponibilidad» para conservar su historial.',
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    'Otras secciones de la bodega',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  for (final s in seccionesBodega)
                    if (s != _principal)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: DropdownButtonFormField<String>(
                          initialValue: _inventario[s] ?? '',
                          isExpanded: true,
                          decoration: InputDecoration(labelText: s),
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text('No vende'),
                            ),
                            for (final e in estados)
                              DropdownMenuItem(value: e, child: Text(e)),
                          ],
                          onChanged: _busy
                              ? null
                              : (v) => setState(() {
                                  if (v == null || v.isEmpty) {
                                    _inventario.remove(s);
                                  } else {
                                    _inventario[s] = v;
                                  }
                                }),
                        ),
                      ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _precio,
                    enabled: !_busy,
                    textInputAction: TextInputAction.next,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Precio referencial',
                      prefixText: 'Bs ',
                    ),
                    validator: (v) {
                      final n = double.tryParse(
                        (v ?? '').trim().replaceAll(',', '.'),
                      );
                      return n == null || !n.isFinite || n < 0 || n > 100000
                          ? 'Ingresa un precio entre 0 y 100000.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _direccion,
                    enabled: !_busy,
                    maxLength: 200,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Dirección'),
                    validator: (v) => _required(v, 5),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _horario,
                    enabled: !_busy,
                    maxLength: 100,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Horario de atención',
                      hintText: 'Lun–Sáb, 08:00–18:00',
                    ),
                    validator: (v) => _required(v, 3),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _telefono,
                    enabled: !_busy,
                    maxLength: 20,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Teléfono de contacto',
                    ),
                    validator: (v) =>
                        RegExp(r'^\+?[\d\s()-]{8,20}$')
                                .hasMatch(v?.trim() ?? '') &&
                            (v ?? '').replaceAll(RegExp(r'\D'), '').length >= 8
                        ? null
                        : 'Ingresa un teléfono válido (al menos 8 dígitos).',
                  ),
                  const SizedBox(height: 24),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                  AppButton(
                    label: 'Guardar punto',
                    icon: Icons.check_rounded,
                    busy: _busy,
                    onPressed: _save,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
