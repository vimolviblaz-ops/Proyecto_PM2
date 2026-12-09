import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../main.dart';
import '../models/punto_distribucion.dart';
import '../theme/app_theme.dart';
import '../widgets/common/map_view.dart';
import '../widgets/common/pill_chip.dart';
import '../widgets/common/point_card.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/status_pill.dart';
import 'home_shell.dart';

/// Mapa de Cochabamba con los puntos filtrados, coloreados por estado.
class MapaScreen extends StatefulWidget {
  const MapaScreen({super.key});
  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  final _map = MapController();
  PuntoDistribucion? _sel;

  void _irAZona(String zona) {
    final state = AppScope.read(context);
    state.filtrar(zona: zona);
    final c = centrosZona[zona];
    if (c != null) {
      _map.move(LatLng(c.$1, c.$2), 14);
    } else {
      _map.move(cochabamba, 12);
    }
    setState(() => _sel = null);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final puntos = state.filtrados;
    final zonaUsuario = centrosZona[state.usuario?.zona];
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(
              Space.screen,
              Space.l,
              Space.screen,
              Space.m,
            ),
            child: ScreenHeader(
              step: 3,
              title: 'Mira dónde hay en el mapa',
              highlight: 'en el mapa',
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              children: [
                for (final z in zonas)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: PillChip(
                      label: z == zonas.first ? 'Todas' : z,
                      selected: state.zona == z,
                      onTap: () => _irAZona(z),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.m),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                0,
                Space.screen,
                Space.l,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Space.rCard),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.surfaceMuted,
                    border: Border.all(color: p.border),
                  ),
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _map,
                        options: MapOptions(
                          initialCenter: zonaUsuario == null
                              ? cochabamba
                              : LatLng(zonaUsuario.$1, zonaUsuario.$2),
                          initialZoom: 13,
                          minZoom: 10,
                          maxZoom: 18,
                          onTap: (_, _) => setState(() => _sel = null),
                        ),
                        children: [
                          capaTeselas(context),
                          MarkerLayer(
                            markers: [
                              for (final punto in puntos)
                                Marker(
                                  point: ubicacionDe(punto),
                                  width: 44,
                                  height: 44,
                                  child: Semantics(
                                    button: true,
                                    label:
                                        '${punto.nombre}, ${etiquetaEstado(punto.estado)}',
                                    child: GestureDetector(
                                      onTap: () => setState(() => _sel = punto),
                                      child: PuntoMarker(
                                        punto: punto,
                                        selected: _sel?.id == punto.id,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const OsmAttribution(),
                        ],
                      ),
                      Positioned(
                        left: 12,
                        top: 12,
                        child: _Leyenda(total: puntos.length),
                      ),
                      Positioned(
                        right: 12,
                        top: 12,
                        child: Column(
                          children: [
                            _BotonMapa(
                              icon: Icons.add_rounded,
                              tooltip: 'Acercar',
                              onTap: () => _map.move(
                                _map.camera.center,
                                _map.camera.zoom + 1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _BotonMapa(
                              icon: Icons.remove_rounded,
                              tooltip: 'Alejar',
                              onTap: () => _map.move(
                                _map.camera.center,
                                _map.camera.zoom - 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedPositioned(
                        duration: motion(context, AppMotion.normal),
                        curve: AppMotion.out,
                        left: 12,
                        right: 12,
                        bottom: _sel == null ? -220 : 12,
                        child: _sel == null
                            ? const SizedBox.shrink()
                            : PointCard(
                                punto: _sel!,
                                favorita: state.favoritas.contains(_sel!.zona),
                                onTap: () =>
                                    HomeShell.of(context)?.abrirDetalle(_sel!),
                              ),
                      ),
                      if (!state.enLinea)
                        Positioned(
                          left: 12,
                          bottom: 12,
                          child: Text(
                            t.caps('Sin conexión: el mapa puede no cargar'),
                            style: t.label(color: p.warning),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda({required this.total});
  final int total;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: .94),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${total.toString().padLeft(2, '0')} puntos',
            style: t.mono(12, 700).copyWith(color: p.accent),
          ),
          const SizedBox(height: 6),
          for (final e in estados)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: p.estado(e),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    t.caps(etiquetaEstado(e)),
                    style: t.label(size: p.dark ? 11 : 9.5),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BotonMapa extends StatelessWidget {
  const _BotonMapa({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: p.border),
      ),
      child: IconButton(tooltip: tooltip, icon: Icon(icon), onPressed: onTap),
    );
  }
}
