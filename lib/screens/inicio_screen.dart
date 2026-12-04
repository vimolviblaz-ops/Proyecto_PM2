import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../database/abasto_repository.dart';
import '../models/punto_distribucion.dart';
import '../theme/app_theme.dart';
import '../widgets/punto_card.dart';
import 'detalle_screen.dart';

class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key, required this.repository});
  final AbastoRepository repository;
  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  final _search = TextEditingController();
  List<PuntoDistribucion> _puntos = [];
  Set<String> _favoritas = {};
  String _zona = zonas.first,
      _tipo = tipos.first,
      _estado = 'Todos los estados',
      _query = '';
  int _tab = 0;
  bool _loading = true, _error = false, _guardandoZona = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final puntos = await widget.repository.cargarPuntos();
      final favoritas = await widget.repository.cargarFavoritas();
      if (mounted) {
        setState(() {
          _puntos = puntos;
          _favoritas = favoritas;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = true;
          _loading = false;
        });
      }
    }
  }

  List<PuntoDistribucion> get _filtrados => _puntos
      .where(
        (p) =>
            (_zona == zonas.first || p.zona == _zona) &&
            (_tipo == tipos.first || p.tipoInsumo == _tipo) &&
            (_estado == 'Todos los estados' || p.estado == _estado) &&
            '${p.nombre} ${p.zona} ${p.direccion}'.toLowerCase().contains(
              _query.toLowerCase().trim(),
            ),
      )
      .toList();
  void _clear() {
    _search.clear();
    setState(() {
      _query = '';
      _zona = zonas.first;
      _tipo = tipos.first;
      _estado = 'Todos los estados';
    });
  }

  Future<void> _favorite(String zona, bool value) async {
    await widget.repository.guardarFavorita(zona, value);
    if (mounted) {
      setState(() {
        if (value) {
          _favoritas.add(zona);
        } else {
          _favoritas.remove(zona);
        }
      });
    }
  }

  void _detail(PuntoDistribucion punto) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => DetalleScreen(
          punto: punto,
          favorita: _favoritas.contains(punto.zona),
          persistente: widget.repository.persistente,
          onFavorite: (v) => _favorite(punto.zona, v),
          onReport: (estado) async {
            final fecha = DateTime.now();
            await widget.repository.reportar(punto.id!, estado, fecha);
            if (mounted) {
              setState(() {
                punto.estado = estado;
                punto.ultimaActualizacion = fecha.toIso8601String();
              });
            }
          },
        ),
      ),
    );
  }

  Future<void> _filters() async {
    var zona = _zona;
    var estado = _estado;
    final apply = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Encuentra lo que necesitas',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 24),
                  DropdownButtonFormField<String>(
                    initialValue: zona,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Zona'),
                    items: zonas
                        .map((z) => DropdownMenuItem(value: z, child: Text(z)))
                        .toList(),
                    onChanged: (v) => update(() => zona = v!),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Disponibilidad',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: ['Todos los estados', ...estados]
                        .map(
                          (s) => ChoiceChip(
                            label: Text(s),
                            selected: estado == s,
                            onSelected: (_) => update(() => estado = s),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Mostrar resultados'),
                  ),
                  TextButton(
                    onPressed: () => update(() {
                      zona = zonas.first;
                      estado = 'Todos los estados';
                    }),
                    child: const Text('Restablecer filtros'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (apply == true && mounted) {
      setState(() {
        _zona = zona;
        _estado = estado;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error
              ? Center(
                  child: EmptyView(
                    title: 'No pudimos cargar los puntos',
                    message: 'Vuelve a intentar abrir los datos de este dispositivo.',
                    action: 'Reintentar',
                    onAction: _load,
                    icon: Icons.cloud_off_outlined,
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                    children: [
                      _header(),
                      const SizedBox(height: 26),
                      if (!widget.repository.persistente)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 18),
                          child: _notice(
                            'Vista previa: los cambios duran esta sesión. El guardado sin conexión está disponible en la app móvil.',
                            Icons.info_outline,
                          ),
                        ),
                      AnimatedSwitcher(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        child: _tab == 0 ? _explorar() : _zonasView(),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    ),
    bottomNavigationBar: NavigationBar(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.lime,
      selectedIndex: _tab,
      onDestinationSelected: (i) => setState(() => _tab = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.explore_outlined),
          selectedIcon: Icon(Icons.explore_rounded),
          label: 'Explorar',
        ),
        NavigationDestination(
          icon: Icon(Icons.bookmark_border_rounded),
          selectedIcon: Icon(Icons.bookmark_rounded),
          label: 'Mis zonas',
        ),
      ],
    ),
  );
  Widget _header() => Row(
    children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(
          Icons.holiday_village_outlined,
          color: AppColors.lime,
          size: 26,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          'AbastoZona',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.science_outlined, size: 15, color: AppColors.green),
            SizedBox(width: 5),
            Text(
              'Demo',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ],
  );
  Widget _explorar() {
    final filtered = _filtrados;
    final active = _zona != zonas.first || _estado != 'Todos los estados';
    return Column(
      key: const ValueKey('explorar'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.location_on_rounded,
              color: AppColors.green,
              size: 16,
            ),
            const SizedBox(width: 5),
            Text(
              'Cochabamba, Bolivia',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Lo esencial,\ncerca de ti.',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 10),
        const Text(
          'Encuentra gas, agua y abastos en tu zona.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 22),
        _hero(),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Buscar punto o zona',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Borrar búsqueda',
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Badge(
              isLabelVisible: active,
              child: IconButton.filled(
                tooltip: 'Filtrar por zona y estado',
                onPressed: _filters,
                style: IconButton.styleFrom(
                  minimumSize: const Size(54, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.tune_rounded),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: tipos
                .map(
                  (tipo) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      showCheckmark: false,
                      avatar: Icon(
                        tipo == 'Todos'
                            ? Icons.grid_view_rounded
                            : iconoInsumo(tipo),
                        size: 18,
                        color: _tipo == tipo ? Colors.white : AppColors.green,
                      ),
                      label: Text(
                        tipo == 'Garrafa GLP'
                            ? 'Gas GLP'
                            : tipo == 'Otros'
                            ? 'Abastos'
                            : tipo,
                      ),
                      selected: _tipo == tipo,
                      selectedColor: AppColors.green,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        color: _tipo == tipo ? Colors.white : AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                      side: BorderSide(
                        color: _tipo == tipo ? AppColors.green : AppColors.line,
                      ),
                      onSelected: (_) => setState(() => _tipo = tipo),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        if (active)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (_zona != zonas.first)
                  InputChip(
                    label: Text(_zona),
                    onDeleted: () => setState(() => _zona = zonas.first),
                  ),
                if (_estado != 'Todos los estados')
                  InputChip(
                    label: Text(_estado),
                    onDeleted: () =>
                        setState(() => _estado = 'Todos los estados'),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(
                'Puntos de distribución',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Text(
              '${filtered.length} ${filtered.length == 1 ? 'punto' : 'puntos'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          EmptyView(
            title: 'Sin puntos con estos filtros',
            message: 'Prueba otra zona, insumo o disponibilidad.',
            action: 'Limpiar filtros',
            onAction: _clear,
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 720
                  ? 3
                  : constraints.maxWidth > 520
                  ? 2
                  : 1;
              final width =
                  (constraints.maxWidth - (columns - 1) * 14) / columns;
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: filtered
                    .map(
                      (p) => SizedBox(
                        width: width,
                        child: PuntoCard(punto: p, onTap: () => _detail(p)),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        const SizedBox(height: 22),
        _notice(
          'Información de ejemplo para explorar la app. Los reportes se guardan solo en este dispositivo.',
          Icons.verified_user_outlined,
        ),
      ],
    );
  }

  Widget _hero() => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 480),
    curve: Curves.easeOutCubic,
    builder: (context, value, child) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, 10 * (1 - value)),
        child: child,
      ),
    ),
    child: Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -32,
            bottom: -40,
            child: Icon(
              Icons.holiday_village_outlined,
              size: 210,
              color: Colors.white.withValues(alpha: .045),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Un barrio informado,\nun día más tranquilo.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Consulta disponibilidad antes de salir.',
                        style: TextStyle(
                          color: Color(0xFFC2D7D0),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lime,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.storefront_outlined,
                              size: 15,
                              color: AppColors.ink,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${_puntos.where((p) => p.estado == 'Disponible').length} puntos disponibles',
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.propane_tank_outlined,
                  size: 66,
                  color: AppColors.lime,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  Widget _notice(String text, IconData icon) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 17, color: AppColors.muted),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
    ],
  );
  Widget _zonasView() => Column(
    key: const ValueKey('zonas'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Tu barrio, a mano.',
        style: Theme.of(context).textTheme.headlineLarge,
      ),
      const SizedBox(height: 10),
      Text(
        widget.repository.persistente
            ? 'Guarda tus zonas y consulta sus puntos sin conexión.'
            : 'Explora tus zonas favoritas durante esta sesión.',
        style: const TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 24),
      if (_favoritas.isEmpty)
        EmptyView(
          title: 'Tu primera zona favorita',
          message: 'Guarda una zona de la lista de abajo para tener sus puntos siempre a mano.',
          action: 'Explorar puntos',
          onAction: () => setState(() => _tab = 0),
          icon: Icons.bookmark_add_outlined,
        ),
      ...zonas.skip(1).map((z) {
        final saved = _favoritas.contains(z);
        final points = _puntos.where((p) => p.zona == z).toList();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: saved ? AppColors.lime : AppColors.canvas,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.holiday_village_outlined,
                          color: AppColors.green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              z,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${points.length} puntos de distribución',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: saved ? 'Quitar $z' : 'Guardar $z',
                        onPressed: _guardandoZona
                            ? null
                            : () async {
                                setState(() => _guardandoZona = true);
                                try {
                                  await _favorite(z, !saved);
                                } catch (_) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'No se pudo guardar la zona. Intenta de nuevo.',
                                        ),
                                      ),
                                    );
                                  }
                                } finally {
                                  if (mounted) {
                                    setState(() => _guardandoZona = false);
                                  }
                                }
                              },
                        icon: Icon(
                          saved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: AppColors.green,
                        ),
                      ),
                    ],
                  ),
                  if (saved) ...[
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    ...points.map(
                      (p) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          p.nombre,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${p.tipoInsumo} • ${p.estado}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _detail(p),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      }),
      const SizedBox(height: 12),
      _notice(
        widget.repository.persistente
            ? 'Guardado en este dispositivo. Puedes consultar los datos aunque no tengas internet.'
            : 'Vista previa sin guardado permanente. Usa Android o iOS para SQLite.',
        Icons.offline_pin_outlined,
      ),
    ],
  );
}
