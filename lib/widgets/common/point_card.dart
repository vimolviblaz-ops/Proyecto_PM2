import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/punto_distribucion.dart';
import '../../theme/app_theme.dart';
import '../effects/micro.dart';
import 'app_background.dart';
import 'status_pill.dart';

/// Un dato con más de 24 h se considera "sin datos recientes".
bool datoReciente(PuntoDistribucion p) {
  final f = p.fechaActualizacion;
  return f != null && DateTime.now().difference(f).inHours < 24;
}

String precioBs(double precio) =>
    'Bs ${precio.toStringAsFixed(precio.truncateToDouble() == precio ? 0 : 2)}';

/// Tarjeta de punto (tema claro) o fila numerada tipo editor (tema oscuro).
class PointCard extends StatelessWidget {
  const PointCard({
    super.key,
    required this.punto,
    required this.onTap,
    this.favorita = false,
    this.onFavorite,
    this.index = 0,
  });
  final PuntoDistribucion punto;
  final VoidCallback onTap;
  final bool favorita;
  final VoidCallback? onFavorite;
  final int index;

  @override
  Widget build(BuildContext context) =>
      context.palette.dark ? _fila(context) : _tarjeta(context);

  String get _semantica =>
      '${punto.nombre}, ${punto.zona}, ${punto.tipoInsumo}, '
      '${etiquetaEstado(punto.estado)}, ${precioBs(punto.precio)}';

  Widget _tarjeta(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final agotado = punto.estado == 'Agotado';
    return Semantics(
      button: true,
      label: _semantica,
      child: AnimatedOpacity(
        opacity: agotado ? .6 : 1,
        duration: motion(context, AppMotion.normal),
        child: PressScale(
          child: Hero(
            tag: 'punto-${punto.id}',
            flightShuttleBuilder: heroShuttle,
            child: SurfaceCard(
              onTap: onTap,
              padding: const EdgeInsets.all(Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.caps(punto.zona),
                          style: t.label(color: p.accent),
                        ),
                      ),
                      StatusPill(punto.estado, fresh: datoReciente(punto)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              punto.nombre,
                              style: t.cardTitle(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              punto.direccion,
                              style: t.secondary(13),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (onFavorite != null)
                        FavoriteButton(
                          active: favorita,
                          onPressed: onFavorite!,
                          zona: punto.zona,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            iconoInsumo(punto.tipoInsumo),
                            size: 17,
                            color: p.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(punto.tipoInsumo, style: t.secondary(13)),
                        ],
                      ),
                      Text(precioBs(punto.precio), style: t.body(13, 700)),
                      Text(
                        haceCuanto(punto.fechaActualizacion),
                        style: t.mono(11),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fila(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final color = datoReciente(punto) ? p.estado(punto.estado) : p.textDisabled;
    return Semantics(
      button: true,
      label: _semantica,
      excludeSemantics: true,
      child: Opacity(
        opacity: punto.estado == 'Agotado' ? .6 : 1,
        child: Hero(
          tag: 'punto-${punto.id}',
          flightShuttleBuilder: heroShuttle,
          child: Material(
            color: p.surfaceElevated,
            borderRadius: BorderRadius.circular(Space.rRow),
            child: InkWell(
              borderRadius: BorderRadius.circular(Space.rRow),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Text(
                        (index + 1).toString().padLeft(2, '0'),
                        style: t.mono(12, 600).copyWith(color: p.accent),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              punto.nombre.toLowerCase(),
                              style: t
                                  .mono(13, 600)
                                  .copyWith(color: p.textPrimary),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${punto.zona.toLowerCase()} · ${punto.tipoInsumo.toLowerCase()} · ${precioBs(punto.precio).toLowerCase()}',
                              style: t.mono(11),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        datoReciente(punto)
                            ? etiquetaEstado(punto.estado).toLowerCase()
                            : 'sin datos',
                        style: t.mono(12, 600).copyWith(color: color),
                      ),
                      if (onFavorite != null)
                        FavoriteButton(
                          active: favorita,
                          onPressed: onFavorite!,
                          zona: punto.zona,
                          size: 18,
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

/// Corazón de favorito con pop y vibración ligera.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.active,
    required this.onPressed,
    required this.zona,
    this.size = 22,
  });
  final bool active;
  final VoidCallback onPressed;
  final String zona;
  final double size;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return IconButton(
      tooltip: active
          ? 'Quitar $zona de favoritas'
          : 'Guardar $zona en favoritas',
      onPressed: () {
        HapticFeedback.lightImpact();
        onPressed();
      },
      icon: PopIn(
        delay: Duration.zero,
        angle: 0,
        trigger: active,
        initial: false,
        child: Icon(
          active ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          size: size,
          color: active ? p.accent : p.textSecondary,
        ),
      ),
    );
  }
}

/// Esqueleto de carga para la lista.
class PointCardSkeleton extends StatelessWidget {
  const PointCardSkeleton({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(Space.l),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(Space.rCard),
        border: p.dark ? Border.all(color: p.border) : null,
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Shimmer(width: 90, height: 10),
          SizedBox(height: 12),
          Shimmer(width: 200, height: 18),
          SizedBox(height: 8),
          Shimmer(height: 12),
          SizedBox(height: 14),
          Shimmer(width: 140, height: 12),
        ],
      ),
    );
  }
}

/// Vuelo del Hero tarjeta → detalle sin desbordes: el contenido se recorta
/// mientras el tamaño cambia.
Widget heroShuttle(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection direction,
  BuildContext fromContext,
  BuildContext toContext,
) {
  final hero =
      (direction == HeroFlightDirection.push ? toContext : fromContext).widget
          as Hero;
  return Material(
    type: MaterialType.transparency,
    child: ClipRect(
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minHeight: 0,
        maxHeight: double.infinity,
        child: hero.child,
      ),
    ),
  );
}
