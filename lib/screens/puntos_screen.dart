import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../main.dart';
import '../models/punto_distribucion.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/editor_window.dart';
import '../widgets/common/pill_chip.dart';
import '../widgets/common/point_card.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/effects/micro.dart';
import '../widgets/effects/scramble_text.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'filtros_sheet.dart';
import 'home_shell.dart';
import 'punto_form_screen.dart';
import 'requiere_cuenta.dart';

const ordenes = ['Recomendados', 'Menor precio', 'Más recientes', 'Nombre'];

/// Lista de puntos de distribución con búsqueda, filtros y orden.
class PuntosScreen extends StatefulWidget {
  const PuntosScreen({super.key});
  @override
  State<PuntosScreen> createState() => _PuntosScreenState();
}

class _PuntosScreenState extends State<PuntosScreen> {
  late final TextEditingController _search = TextEditingController(
    text: AppScope.read(context).consulta,
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _nuevoPunto() async {
    final state = AppScope.read(context);
    final saved = await Navigator.push<PuntoDistribucion>(
      context,
      appRoute(context, const PuntoFormScreen()),
    );
    if (saved != null && mounted) {
      mostrarMensaje(
        context,
        state.esComunidad
            ? 'Punto registrado en Comunidad'
            : 'Punto registrado',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final lista = state.filtrados;
    final shell = HomeShell.of(context);
    String two(int n) => n.toString().padLeft(2, '0');
    final chips = <(String, VoidCallback)>[
      if (state.zona != zonas.first)
        (state.zona, () => state.filtrar(zona: zonas.first)),
      if (state.tipo != tipos.first)
        (state.tipo, () => state.filtrar(tipo: tipos.first)),
      if (state.estado != 'Todos los estados')
        (state.estado, () => state.filtrar(estado: 'Todos los estados')),
    ];

    final items = [
      for (final (i, punto) in lista.indexed)
        Padding(
          key: ValueKey(punto.id),
          padding: EdgeInsets.only(bottom: p.dark ? 6 : 12),
          child: Reveal(
            index: i,
            child: PointCard(
              punto: punto,
              index: i,
              favorita: state.favoritas.contains(punto.zona),
              onFavorite: () => _toggle(punto.zona),
              onTap: () => shell?.abrirDetalle(punto),
            ),
          ),
        ),
    ];

    Widget contenido;
    if (state.cargando && state.puntos.isEmpty) {
      contenido = Column(
        children: [
          const Center(child: SearchingLens()),
          for (var i = 0; i < 3; i++)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: PointCardSkeleton(),
            ),
        ],
      );
    } else if (state.error && state.puntos.isEmpty) {
      contenido = _Vacio(
        titulo: 'No pudimos cargar los puntos',
        texto: state.esComunidad
            ? 'El servidor de Comunidad no responde. Revisa tu conexión.'
            : 'Intenta de nuevo.',
        accion: 'Reintentar',
        onAccion: state.cargar,
      );
    } else if (lista.isEmpty) {
      contenido = _Vacio(
        titulo: state.puntos.isEmpty
            ? 'Aún no hay puntos'
            : 'Ningún punto coincide',
        texto: state.puntos.isEmpty && state.esComunidad
            ? 'Registra el primer punto de tu barrio.'
            : 'Prueba con otra zona, insumo o estado.',
        accion: state.hayFiltros ? 'Limpiar filtros' : null,
        onAccion: () async {
          _search.clear();
          state.limpiarFiltros();
        },
      );
    } else if (p.dark) {
      contenido = EditorWindow(
        tab: 'puntos',
        footer: 'catalogo · ${two(lista.length)} resultados',
        padding: const EdgeInsets.all(8),
        child: Column(children: items),
      );
    } else {
      contenido = LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < 700) return Column(children: items);
          return Wrap(
            spacing: 12,
            children: [
              for (final it in items)
                SizedBox(width: (c.maxWidth - 12) / 2, child: it),
            ],
          );
        },
      );
    }

    return Stack(
      children: [
        TabScroll(
          onRefresh: state.sincronizar,
          children: [
            ScreenHeader(
              step: 2,
              title: 'Puntos de distribución',
              highlight: 'de distribución',
              trailing: ScrambleText(
                '${two(lista.length)} / ${two(state.puntos.length)} puntos',
                style: t.mono(12, 600).copyWith(color: p.accent),
              ),
            ),
            const SizedBox(height: Space.xl),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: (v) => state.filtrar(consulta: v),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Buscar nombre, zona o dirección',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Borrar búsqueda',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _search.clear();
                                state.filtrar(consulta: '');
                              },
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => mostrarFiltros(context),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: p.surface,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.tune_rounded, color: p.accent, size: 20),
                        const SizedBox(width: 6),
                        Text('Filtros', style: t.body(14, 600)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.m),
            AnimatedSize(
              duration: motion(context, const Duration(milliseconds: 200)),
              curve: AppMotion.out,
              alignment: Alignment.topLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (label, quitar) in chips)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: PillChip(
                          label: label,
                          selected: true,
                          onTap: quitar,
                          onRemove: quitar,
                        ),
                      ),
                    PopupMenuButton<String>(
                      tooltip: 'Ordenar',
                      initialValue: state.orden,
                      onSelected: (o) => state.filtrar(orden: o),
                      itemBuilder: (_) => [
                        for (final o in ordenes)
                          PopupMenuItem(value: o, child: Text(o)),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.swap_vert_rounded,
                              size: 18,
                              color: p.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              t.caps('Orden: ${state.orden}'),
                              style: t.label(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (state.desdeCache)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  t.caps('Sin conexión · mostrando datos guardados'),
                  style: t.label(color: p.warning),
                ),
              ),
            if (!state.esComunidad && !state.cargando)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Datos de demostración guardados en tu dispositivo.',
                  style: t.secondary(12),
                ),
              ),
            const SizedBox(height: Space.l),
            contenido,
            if (state.puedeRegistrarPuntos) const SizedBox(height: 72),
          ],
        ),
        if (state.puedeRegistrarPuntos)
          Positioned(
            right: Space.screen,
            bottom: Space.l,
            child: FloatingActionButton.extended(
              onPressed: _nuevoPunto,
              backgroundColor: p.accent,
              foregroundColor: p.onAccent,
              icon: const Icon(Icons.add_location_alt_outlined),
              label: Text(
                'Registrar punto',
                style: t.body(14, 600).copyWith(color: p.onAccent),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _toggle(String zona) async {
    final state = AppScope.read(context);
    if (!await exigirCuenta(context, 'guardar zonas')) return;
    final antes = state.favoritas.contains(zona);
    try {
      await state.toggleFavorita(zona);
      if (mounted) {
        mostrarMensaje(
          context,
          antes
              ? '$zona quitada de tus zonas'
              : '$zona guardada para ver sin conexión',
        );
      }
    } catch (_) {
      if (mounted) mostrarMensaje(context, 'No se pudo guardar la zona.');
    }
  }
}

class _Vacio extends StatelessWidget {
  const _Vacio({
    required this.titulo,
    required this.texto,
    this.accion,
    this.onAccion,
  });
  final String titulo, texto;
  final String? accion;
  final Future<void> Function()? onAccion;
  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 44,
            color: context.palette.textDisabled,
          ),
          const SizedBox(height: 12),
          Text(titulo, style: t.display(22), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(texto, style: t.secondary(14), textAlign: TextAlign.center),
          if (accion != null) ...[
            const SizedBox(height: 16),
            AppButton(
              label: accion!,
              secondary: true,
              expand: false,
              onPressed: () => onAccion?.call(),
            ),
          ],
        ],
      ),
    );
  }
}
