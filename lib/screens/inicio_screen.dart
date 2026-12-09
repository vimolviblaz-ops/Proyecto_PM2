import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../data/catalogo.dart';
import '../models/reporte.dart';
import '../widgets/motion.dart';
import '../widgets/brand.dart';
import 'actividad_view.dart';
import '../database/abasto_repository.dart';
import '../database/http_abasto_repository.dart';
import 'cuenta_screen.dart';
import 'punto_form_screen.dart';
import '../models/punto_distribucion.dart';
import '../theme/app_theme.dart';
import '../widgets/punto_card.dart';
import 'detalle_screen.dart';

class InicioScreen extends StatefulWidget {
  const InicioScreen({
    super.key,
    required this.repository,
    this.initialType = 'Todos',
    this.initialTab = 0,
  });
  final AbastoRepository repository;
  final String initialType;
  final int initialTab;
  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  final _search = TextEditingController();
  List<PuntoDistribucion> _puntos = [];
  Set<String> _favoritas = {};
  List<Reporte> _reportes = [];
  String _orden = 'Recomendados';
  String _zona = zonas.first,
      _tipo = tipos.first,
      _estado = 'Todos los estados',
      _query = '';
  int _tab = 0;
  bool _loading = true, _error = false, _guardandoZona = false;
  HttpAbastoRepository? get _remote => widget.repository is HttpAbastoRepository
      ? widget.repository as HttpAbastoRepository
      : null;
  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<bool> _ensureAccount() async {
    final remote = _remote;
    if (remote == null || remote.cuenta != null) return true;
    final changed = await Navigator.push<bool>(
      context,
      animatedRoute(context, CuentaScreen(repository: remote)),
    );
    if (changed == true && mounted) await _load();
    return remote.cuenta != null;
  }

  Future<void> _account() async {
    final remote = _remote!;
    if (remote.cuenta == null) {
      await _ensureAccount();
      return;
    }
    final logout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(remote.cuenta!.nombre),
        content: Text(
          '${remote.cuenta!.email}\n\nTus datos quedan guardados en tu cuenta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (logout != true) return;
    try {
      await remote.cerrarSesion();
      if (mounted) await _load();
    } on ApiException catch (error) {
      _message(error.message);
      if (mounted && remote.cuenta == null) await _load();
    }
  }

  Future<void> _newPoint() async {
    if (!await _ensureAccount() || !mounted) return;
    final saved = await Navigator.push<PuntoDistribucion>(
      context,
      animatedRoute(context, PuntoFormScreen(repository: _remote!)),
    );
    if (saved != null && mounted) {
      _clear();
      await _load();
      _message('Punto registrado en el servicio');
    }
  }

  void _openReportPoint(int id) {
    final matches = _puntos.where((p) => p.id == id);
    if (matches.isEmpty) {
      _message(
        'Este punto fue retirado. Su reporte se conserva en tu historial.',
      );
      return;
    }
    _detail(matches.first);
  }

  @override
  void initState() {
    super.initState();
    _tipo = widget.initialType;
    _tab = widget.initialTab;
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
      final reportes = await widget.repository.cargarReportes();
      if (mounted) {
        setState(() {
          _puntos = puntos;
          _favoritas = favoritas;
          _reportes = reportes;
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

  List<PuntoDistribucion> get _filtrados => filtrarCatalogo(
    _puntos,
    zona: _zona,
    tipo: _tipo,
    estado: _estado,
    consulta: _query,
    orden: _orden,
  );
  void _clear() {
    _search.clear();
    setState(() {
      _query = '';
      _zona = zonas.first;
      _tipo = tipos.first;
      _estado = 'Todos los estados';
      _orden = 'Recomendados';
    });
  }

  Future<void> _favorite(String zona, bool value) async {
    if (!await _ensureAccount()) {
      throw const ApiException('Inicia sesión para guardar zonas.');
    }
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
      animatedRoute<void>(
        context,
        DetalleScreen(
          punto: punto,
          favorita: _favoritas.contains(punto.zona),
          persistente: widget.repository.persistente,
          compartido: _remote != null,
          beforeWrite: _ensureAccount,
          puedeEditar: () => _remote?.puedeEditar(punto) ?? false,
          onEdit: _remote == null
              ? null
              : () async {
                  final saved = await Navigator.push<PuntoDistribucion>(
                    context,
                    animatedRoute(
                      context,
                      PuntoFormScreen(repository: _remote!, punto: punto),
                    ),
                  );
                  if (saved != null && mounted) {
                    Navigator.pop(context);
                    await _load();
                    _message('Información del punto actualizada');
                  }
                },
          onDelete: _remote == null
              ? null
              : () async {
                  await _remote!.eliminarPunto(punto.id!);
                  if (mounted) {
                    Navigator.pop(context);
                    await _load();
                    _message('Punto retirado del catálogo');
                  }
                },
          onFavorite: (v) => _favorite(punto.zona, v),
          onReport: (estado) async {
            final fecha = DateTime.now();
            await widget.repository.reportar(punto.id!, estado, fecha);
            if (mounted) {
              setState(() {
                punto.estado = _remote?.ultimoPuntoReportado?.estado ?? estado;
                punto.ultimaActualizacion =
                    _remote?.ultimoPuntoReportado?.ultimaActualizacion ??
                    fecha.toIso8601String();
                _reportes.insert(
                  0,
                  Reporte(
                    puntoId: punto.id!,
                    nombre: punto.nombre,
                    zona: punto.zona,
                    estado: estado,
                    fecha: DateTime.parse(punto.ultimaActualizacion),
                  ),
                );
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 900;
      final content = SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: EmptyView(
                        title: 'No pudimos cargar los puntos',
                        message: _remote != null
                            ? 'Comprueba la conexión con el servicio e intenta de nuevo.'
                            : 'Vuelve a intentar abrir los datos de este dispositivo.',
                        action: 'Reintentar',
                        onAction: _load,
                        icon: Icons.cloud_off_outlined,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    color: AppColors.ink,
                    onRefresh: _load,
                    child: ListView(
                      key: PageStorageKey('pagina-$_tab'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 32),
                      children: [
                        _header(),
                        if (!widget.repository.persistente)
                          _pad(
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _notice(
                                'Vista previa: los cambios duran esta sesión. El guardado sin conexión está disponible en la app móvil.',
                                Icons.info_outline,
                              ),
                            ),
                          ),
                        AnimatedSwitcher(
                          duration: motionDuration(context, 260),
                          child: switch (_tab) {
                            0 => _explorar(),
                            1 => _zonasView(),
                            _ => _pad(
                              ActividadView(
                                key: const ValueKey('actividad'),
                                compartido: _remote != null,
                                reportes: _reportes,
                                onExplore: () => setState(() => _tab = 0),
                                onOpen: _openReportPoint,
                              ),
                            ),
                          },
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      );
      const destinations = [
        (Icons.storefront_outlined, Icons.storefront, 'Explorar'),
        (Icons.bookmark_border_rounded, Icons.bookmark_rounded, 'Mis zonas'),
        (Icons.receipt_long_outlined, Icons.receipt_long, 'Actividad'),
      ];
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          floatingActionButton:
              _remote != null && !_loading && !_error && _tab == 0
              ? FloatingActionButton.extended(
                  onPressed: _newPoint,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('REGISTRAR PUNTO'),
                )
              : null,
          body: wide
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _tab,
                      onDestinationSelected: (i) => setState(() => _tab = i),
                      labelType: NavigationRailLabelType.all,
                      leading: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: IconButton(
                          tooltip: 'Volver al inicio',
                          onPressed: () => Navigator.maybePop(context),
                          icon: const Icon(
                            Icons.storefront_rounded,
                            color: AppColors.ink,
                            size: 28,
                          ),
                        ),
                      ),
                      destinations: [
                        for (final d in destinations)
                          NavigationRailDestination(
                            icon: Icon(d.$1),
                            selectedIcon: Icon(d.$2),
                            label: Text(d.$3.toUpperCase()),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: content),
                  ],
                )
              : content,
          bottomNavigationBar: wide
              ? null
              : DecoratedBox(
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.line)),
                  ),
                  child: NavigationBar(
                    selectedIndex: _tab,
                    onDestinationSelected: (i) => setState(() => _tab = i),
                    destinations: [
                      for (final d in destinations)
                        NavigationDestination(
                          icon: Icon(d.$1),
                          selectedIcon: Icon(d.$2),
                          label: d.$3.toUpperCase(),
                        ),
                    ],
                  ),
                ),
        ),
      );
    },
  );

  Widget _pad(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: child,
  );

  /// Barra superior: zona activa a la izquierda, acciones a la derecha.
  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
    child: Row(
      children: [
        if (Navigator.canPop(context))
          IconButton(
            tooltip: 'Volver al inicio',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
          )
        else
          const SizedBox(width: 12),
        Flexible(
          flex: 4,
          child: InkWell(
            onTap: _filters,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Caps(
                      _zona == zonas.first ? 'Todas las zonas' : 'Zona $_zona',
                      size: 11,
                    ),
                  ),
                  const Icon(Icons.expand_more_rounded, size: 18),
                ],
              ),
            ),
          ),
        ),
        const Spacer(),
        if (_remote != null) ...[
          IconButton(
            tooltip: 'Actualizar catálogo',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: _remote!.cuenta == null ? 'Iniciar sesión' : 'Mi cuenta',
            onPressed: _account,
            icon: Icon(
              _remote!.cuenta == null
                  ? Icons.person_outline_rounded
                  : Icons.account_circle_rounded,
            ),
          ),
        ] else
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(3),
            ),
            child: const Caps('Local', size: 9.5),
          ),
      ],
    ),
  );

  bool get _sinFiltros =>
      _tipo == tipos.first &&
      _zona == zonas.first &&
      _estado == 'Todos los estados' &&
      _query.isEmpty;

  Widget _explorar() {
    final filtered = _filtrados;
    final active = _zona != zonas.first || _estado != 'Todos los estados';
    final destacados = _puntos.where((p) => p.estado == 'Disponible').toList();
    return Column(
      key: const ValueKey('explorar'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _pad(_tarjetaResumen()),
        const SizedBox(height: 14),
        InfoStrip(
          text: _remote != null
              ? 'Información aportada por vecinos'
              : 'Datos de ejemplo · Cochabamba',
          action: 'Filtrar',
          onAction: _filters,
        ),
        const SizedBox(height: 22),
        _pad(
          Text(
            _tipo == 'Otros' ? 'Los abastos de tu zona' : 'Explora tu barrio',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
        ),
        const SizedBox(height: 6),
        _pad(
          const Text(
            'Disponibilidad, precios y horarios en un solo lugar.',
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ),
        const SizedBox(height: 16),
        _categorias(),
        const SizedBox(height: 18),
        _pad(_buscador(active)),
        if (active)
          _pad(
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
          ),
        if (_sinFiltros && destacados.isNotEmpty) ...[
          const SizedBox(height: 28),
          _pad(
            _seccion(
              'Disponible ahora',
              onMore: () {
                setState(() => _estado = 'Disponible');
              },
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 160 + 100 * MediaQuery.textScalerOf(context).scale(1),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: destacados.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) => SizedBox(
                width: 148,
                child: PuntoTile(
                  punto: destacados[i],
                  onTap: () => _detail(destacados[i]),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 28),
        _pad(
          Row(
            children: [
              const Expanded(child: Caps('Puntos de distribución', size: 13)),
              Text(
                '${filtered.length} ${filtered.length == 1 ? 'punto' : 'puntos'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        _pad(
          Align(
            alignment: Alignment.centerRight,
            child: PopupMenuButton<String>(
              tooltip: 'Ordenar puntos',
              initialValue: _orden,
              onSelected: (v) => setState(() => _orden = v),
              itemBuilder: (_) => [
                'Recomendados',
                'Menor precio',
                'Más recientes',
                'Nombre',
              ].map((v) => PopupMenuItem(value: v, child: Text(v))).toList(),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sort_rounded, size: 16),
                    const SizedBox(width: 6),
                    Text(_orden, style: const TextStyle(fontSize: 13)),
                    const Icon(Icons.expand_more_rounded, size: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_puntos.isEmpty && _remote != null)
          _pad(
            EmptyView(
              title: 'Tu barrio empieza contigo',
              message: 'Todavía no hay establecimientos registrados. Añade el primer punto con información que puedas confirmar.',
              action: 'Registrar el primer punto',
              onAction: _newPoint,
              icon: Icons.add_business_outlined,
            ),
          )
        else if (filtered.isEmpty)
          _pad(
            EmptyView(
              title: 'Sin puntos con estos filtros',
              message: 'Prueba otra zona, insumo o disponibilidad.',
              action: 'Limpiar filtros',
              onAction: _clear,
            ),
          )
        else
          _pad(
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth > 760
                    ? 4
                    : constraints.maxWidth > 520
                    ? 3
                    : constraints.maxWidth >= 300
                    ? 2
                    : 1;
                final width =
                    (constraints.maxWidth - (columns - 1) * 12) / columns;
                return Wrap(
                  spacing: 12,
                  runSpacing: 22,
                  children: filtered
                      .map(
                        (p) => SizedBox(
                          width: width,
                          child: Reveal(
                            key: ValueKey(
                              '${p.id}-$_tipo-$_zona-$_estado-$_query-$_orden',
                            ),
                            index: filtered.indexOf(p),
                            child: PuntoCard(punto: p, onTap: () => _detail(p)),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ),
        const SizedBox(height: 24),
        _pad(
          _notice(
            _remote != null
                ? 'Información aportada por usuarios. Confirma la disponibilidad antes de salir. Desliza para actualizar el catálogo.'
                : 'Información de ejemplo para explorar la app. Los reportes se guardan solo en este dispositivo.',
            Icons.verified_user_outlined,
          ),
        ),
      ],
    );
  }

  Widget _seccion(String title, {VoidCallback? onMore}) => Row(
    children: [
      Expanded(child: Caps(title, size: 13)),
      if (onMore != null)
        IconButton(
          tooltip: 'Ver todo: $title',
          onPressed: onMore,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
    ],
  );

  /// Tarjeta tipo "membresía": marca, ciudad y resumen de disponibilidad.
  Widget _tarjetaResumen() => Container(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
    decoration: BoxDecoration(
      color: AppColors.pale,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Expanded(child: Wordmark(size: 12)),
            Caps('Cochabamba', size: 9.5, color: AppColors.muted),
          ],
        ),
        const SizedBox(height: 14),
        _resumen(),
      ],
    ),
  );

  Widget _categorias() => LayoutBuilder(
    builder: (context, constraints) {
      final available = constraints.maxWidth - 40;
      final tileWidth = available >= 640
          ? (available - 3 * 10) / 4
          : (available * .62).clamp(150.0, 260.0);
      return SizedBox(
        height: 112,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: tipos.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (context, i) {
            final tipo = tipos[i];
            return SizedBox(
              width: tileWidth,
              child: CategoryBanner(
                tipo: tipo,
                title: switch (tipo) {
                  'Todos' => 'Todo',
                  'Garrafa GLP' => 'Gas GLP',
                  'Otros' => 'Abastos',
                  _ => tipo,
                },
                titleSize: 14,
                selected: _tipo == tipo,
                onTap: () => setState(() => _tipo = tipo),
              ),
            );
          },
        ),
      );
    },
  );

  Widget _buscador(bool active) => Row(
    children: [
      Expanded(
        child: TextField(
          controller: _search,
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: 'Buscar punto o zona',
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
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
      const SizedBox(width: 8),
      Badge(
        isLabelVisible: active,
        child: IconButton.filled(
          tooltip: 'Filtrar por zona y estado',
          onPressed: _filters,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.ink,
            minimumSize: const Size(54, 54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          icon: const Icon(Icons.tune_rounded, size: 20),
        ),
      ),
    ],
  );

  Widget _resumen() => Row(
    children: [
      for (final (i, estado) in estados.indexed) ...[
        if (i > 0)
          Container(
            width: 1,
            height: 34,
            color: AppColors.line,
            margin: const EdgeInsets.symmetric(horizontal: 4),
          ),
        Expanded(child: _contador(estado)),
      ],
    ],
  );

  Widget _contador(String estado) {
    final count = _puntos.where((p) => p.estado == estado).length;
    final selected = _estado == estado;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () =>
            setState(() => _estado = selected ? 'Todos los estados' : estado),
        child: AnimatedContainer(
          duration: motionDuration(context, 220),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedSwitcher(
                duration: motionDuration(context),
                child: Text(
                  '$count',
                  key: ValueKey(count),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Icon(Icons.circle, size: 6, color: colorEstado(estado)),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      estado,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _notice(String text, IconData icon) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 16, color: AppColors.muted),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
    ],
  );

  /// Lista de zonas al estilo de selector de tiendas: foto, nombre y acción.
  Widget _zonasView() => _pad(
    Column(
      key: const ValueKey('zonas'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(
          'Tu barrio, a mano.',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 8),
        Text(
          _remote != null
              ? 'Tus zonas favoritas se guardan en tu cuenta.'
              : widget.repository.persistente
              ? 'Guarda tus zonas y consulta sus puntos sin conexión.'
              : 'Explora tus zonas favoritas durante esta sesión.',
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            const Flexible(child: Caps('Todas las zonas', size: 10)),
            const SizedBox(width: 10),
            const Expanded(child: Divider()),
            const SizedBox(width: 10),
            Flexible(
              child: Caps(
                '${_favoritas.length} guardadas',
                size: 10,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_favoritas.isEmpty)
          EmptyView(
            title: 'Tu primera zona favorita',
            message: 'Guarda una zona de la lista de abajo para tener sus puntos siempre a mano.',
            action: 'Explorar puntos',
            onAction: () => setState(() => _tab = 0),
            icon: Icons.bookmark_add_outlined,
          ),
        for (final (i, z) in zonas.skip(1).indexed) _zonaCard(i, z),
        const SizedBox(height: 4),
        _notice(
          _remote != null
              ? 'Las zonas se guardan en el servicio. Necesitas conexión para consultar cambios.'
              : widget.repository.persistente
              ? 'Guardado en este dispositivo. Puedes consultar los datos aunque no tengas internet.'
              : 'Vista previa sin guardado permanente. Usa Android o iOS para SQLite.',
          Icons.offline_pin_outlined,
        ),
      ],
    ),
  );

  Widget _zonaCard(int index, String z) {
    final saved = _favoritas.contains(z);
    final points = _puntos.where((p) => p.zona == z).toList();
    const fotos = ['market', 'groceries', 'water', 'gas'];
    const alineaciones = [
      Alignment.center,
      Alignment.topCenter,
      Alignment.bottomCenter,
      Alignment.centerLeft,
    ];
    Future<void> toggle() async {
      setState(() => _guardandoZona = true);
      try {
        await _favorite(z, !saved);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se pudo guardar la zona. Intenta de nuevo.'),
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _guardandoZona = false);
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.pale,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 96,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Foto(
                    'assets/photos/${fotos[index % fotos.length]}.jpg',
                    alignment: alineaciones[index % alineaciones.length],
                  ),
                  if (saved)
                    const Positioned(
                      top: 10,
                      right: 10,
                      child: Icon(Icons.bookmark_rounded, color: Colors.white),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 150),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Caps(z, size: 12, weight: FontWeight.w700),
                        const SizedBox(height: 4),
                        Text(
                          '${points.length} ${points.length == 1 ? 'punto de distribución' : 'puntos de distribución'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    label: saved ? 'Quitar $z' : 'Guardar $z',
                    excludeSemantics: true,
                    button: true,
                    child: Tooltip(
                      message: saved ? 'Quitar $z' : 'Guardar $z',
                      child: PillButton(
                        label: saved ? 'Guardada' : 'Guardar',
                        icon: saved ? Icons.check_rounded : Icons.add_rounded,
                        filled: saved,
                        onPressed: _guardandoZona ? null : toggle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (saved && points.isNotEmpty)
              Material(
                color: Colors.white,
                child: Column(
                  children: [
                    for (final p in points)
                      ListTile(
                        dense: true,
                        shape: const Border(
                          top: BorderSide(color: AppColors.line),
                        ),
                        title: Text(
                          p.nombre,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${p.tipoInsumo == 'Otros' ? 'Abastos' : p.tipoInsumo} • ${p.estado}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _detail(p),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
