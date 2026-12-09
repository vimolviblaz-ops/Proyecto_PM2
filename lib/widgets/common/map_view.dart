import 'dart:math';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/demo_data.dart';
import '../../models/punto_distribucion.dart';
import '../../theme/app_theme.dart';
import 'status_pill.dart';

const cochabamba = LatLng(-17.3895, -66.1568);

/// Coordenadas del punto; si no tiene (puntos de Comunidad), se ubica cerca
/// del centro de su zona con un desplazamiento estable según su id.
LatLng ubicacionDe(PuntoDistribucion p) {
  if (p.tieneUbicacion) return LatLng(p.latitud!, p.longitud!);
  final c = centrosZona[p.zona] ?? (cochabamba.latitude, cochabamba.longitude);
  final r = Random(p.id ?? p.nombre.hashCode);
  return LatLng(
    c.$1 + (r.nextDouble() - .5) * .008,
    c.$2 + (r.nextDouble() - .5) * .008,
  );
}

/// Capa de teselas de OpenStreetMap. En el tema oscuro se invierte con un
/// filtro para mantener el estilo "terminal".
Widget capaTeselas(BuildContext context) {
  final layer = TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    userAgentPackageName: 'bo.edu.univalle.abastozona',
    maxZoom: 19,
  );
  if (!context.palette.dark) return layer;
  return ColorFiltered(
    colorFilter: const ColorFilter.matrix([
      -0.85, 0, 0, 0, 230, //
      0, -0.85, 0, 0, 230, //
      0, 0, -0.85, 0, 230, //
      0, 0, 0, 1, 0, //
    ]),
    child: layer,
  );
}

/// Atribución obligatoria de OpenStreetMap.
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key});
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomRight,
    child: Container(
      margin: const EdgeInsets.all(6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: context.palette.surface.withValues(alpha: .85),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text('© OpenStreetMap', style: context.type.mono(10)),
    ),
  );
}

/// Marcador redondo con el ícono del insumo y el color del estado.
class PuntoMarker extends StatelessWidget {
  const PuntoMarker({super.key, required this.punto, this.selected = false});
  final PuntoDistribucion punto;
  final bool selected;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = p.estado(punto.estado);
    return AnimatedScale(
      scale: selected ? 1.18 : 1,
      duration: motion(context, AppMotion.fast),
      curve: AppMotion.back,
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          shape: BoxShape.circle,
          border: Border.all(color: color, width: selected ? 3 : 2),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: selected ? .5 : .25),
              blurRadius: selected ? 14 : 6,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Icon(iconoInsumo(punto.tipoInsumo), size: 18, color: color),
      ),
    );
  }
}

/// Mapa pequeño y estático para el detalle de un punto.
class MiniMap extends StatelessWidget {
  const MiniMap({super.key, required this.punto, this.height = 170});
  final PuntoDistribucion punto;
  final double height;
  @override
  Widget build(BuildContext context) {
    final pos = ubicacionDe(punto);
    return Semantics(
      label: 'Mapa: ${punto.direccion}, ${punto.zona}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Space.rCard),
        child: SizedBox(
          height: height,
          child: ColoredBox(
            color: context.palette.surfaceMuted,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: pos,
                initialZoom: 15.5,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
              ),
              children: [
                capaTeselas(context),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: pos,
                      width: 40,
                      height: 40,
                      child: PuntoMarker(punto: punto, selected: true),
                    ),
                  ],
                ),
                const OsmAttribution(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
