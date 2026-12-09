import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/highlight_title.dart';
import '../widgets/common/point_card.dart';
import '../widgets/common/ranking_bar.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/status_pill.dart';
import '../widgets/effects/marquee_text.dart';
import '../widgets/effects/masked_text.dart';
import '../widgets/effects/weight_shift_text.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'home_shell.dart';

/// Inicio: saludo, nombre de la zona gigante con foto dentro de las letras,
/// cinta de insumos, resumen de la zona y accesos rápidos.
class InicioScreen extends StatelessWidget {
  const InicioScreen({super.key});

  static const _fotos = {
    'Cala Cala': 'assets/photos/water.jpg',
    'Queru Queru': 'assets/photos/market.jpg',
    'Sacaba': 'assets/photos/gas.jpg',
    'Centro': 'assets/photos/groceries.jpg',
    'Quillacollo': 'assets/photos/market.jpg',
  };

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final u = state.usuario!;
    final resumen = state.resumen(u.zona);
    final total = state.deZona(u.zona).length;
    final cerca = state.deZona(u.zona).take(3).toList();
    final shell = HomeShell.of(context);
    final ancho = MediaQuery.sizeOf(context).width;
    final heroSize = (ancho < 400 ? 52.0 : 64.0);
    var i = 0;
    Widget r(Widget w) => Reveal(index: i++, child: w);

    return TabScroll(
      onRefresh: state.sincronizar,
      children: [
        r(
          ScreenHeader(
            step: 1,
            title: 'Hola, ${u.primerNombre}. Así está tu zona hoy',
            highlight: 'tu zona',
          ),
        ),
        const SizedBox(height: Space.xl),
        r(
          Semantics(
            label: 'Tu zona: ${u.zona}. Desliza el dedo sobre el nombre.',
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: MaskedText(
                image: AssetImage(_fotos[u.zona] ?? 'assets/photos/market.jpg'),
                colors: [p.accent, p.accentStrong, p.success, p.warning],
                child: WeightShiftText(
                  u.zona.toUpperCase(),
                  style: t.hero(heroSize).copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.l),
        r(
          Column(
            children: [
              MarqueeText(
                items: const [
                  'GAS GLP',
                  'AGUA',
                  'ALIMENTOS',
                  'HIGIENE',
                  'MEDICINAS',
                ],
                style: t.hero(22).copyWith(color: p.textPrimary),
              ),
              const SizedBox(height: 4),
              MarqueeText(
                reverse: true,
                outline: true,
                items: [
                  '$total PUNTOS EN ${u.zona.toUpperCase()}',
                  'ACTUALIZADO ${haceCuantoTexto(state.ultimaSync).toUpperCase()}',
                  if (state.pendientes > 0)
                    '${state.pendientes} REPORTES EN COLA',
                  state.esComunidad ? 'MODO COMUNIDAD' : 'DATOS EN TU CELULAR',
                ],
                style: t.hero(22).copyWith(color: p.accent),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.xxl),
        r(
          _Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionLabel(
                  'Resumen de ${u.zona}',
                  trailing: Text(
                    '${total.toString().padLeft(2, '0')} puntos',
                    style: t.mono(12, 600).copyWith(color: p.accent),
                  ),
                ),
                if (state.cargando && state.puntos.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: PointCardSkeleton(),
                  )
                else
                  for (final (k, e) in resumen.keys.indexed) ...[
                    RankingBar(
                      label: etiquetaEstado(e),
                      value: resumen[e]!,
                      max: total == 0 ? 1 : total,
                      color: p.estado(e),
                      index: k,
                    ),
                    if (k < 2) const SizedBox(height: 14),
                  ],
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.xxl),
        r(const SectionLabel('Accesos rápidos')),
        r(
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth > 560 ? 3 : 1;
              final items = [
                (
                  'Ver puntos',
                  'Lista con filtros por zona, insumo y estado',
                  Icons.list_alt_outlined,
                  () => shell?.irA('Puntos'),
                ),
                (
                  'Ver en el mapa',
                  'Puntos de Cochabamba con su estado',
                  Icons.map_outlined,
                  () => shell?.irA('Mapa'),
                ),
                (
                  'Mis zonas',
                  'Guardadas para consultar sin señal',
                  Icons.favorite_border_rounded,
                  () => shell?.irA('Mis zonas'),
                ),
              ];
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final it in items)
                    SizedBox(
                      width: (c.maxWidth - 12 * (cols - 1)) / cols,
                      child: _Acceso(
                        titulo: it.$1,
                        texto: it.$2,
                        icono: it.$3,
                        onTap: it.$4,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: Space.xxl),
        r(
          Semantics(
            header: true,
            child: HighlightTitle(
              'Puntos cerca de ti',
              highlight: 'cerca de ti',
              style: t.display(24),
            ),
          ),
        ),
        const SizedBox(height: Space.l),
        if (state.error && state.puntos.isEmpty)
          Text(
            'No se pudieron cargar los puntos. Desliza hacia abajo para reintentar.',
            style: t.secondary(14),
          )
        else if (cerca.isEmpty && !state.cargando)
          Text('Todavía no hay puntos en ${u.zona}.', style: t.secondary(14))
        else
          for (final (k, punto) in cerca.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Reveal(
                index: i + k,
                child: PointCard(
                  punto: punto,
                  index: k,
                  favorita: state.favoritas.contains(punto.zona),
                  onTap: () => shell?.abrirDetalle(punto),
                ),
              ),
            ),
      ],
    );
  }
}

String haceCuantoTexto(DateTime? fecha) {
  if (fecha == null) return 'sin sincronizar';
  final m = DateTime.now().difference(fecha).inMinutes;
  if (m < 1) return 'hace instantes';
  if (m < 60) return 'hace $m min';
  return 'hace ${m ~/ 60} h';
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(Space.l + 4),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(Space.rCard),
        boxShadow: p.cardShadow,
        border: p.dark ? Border.all(color: p.border) : null,
      ),
      child: child,
    );
  }
}

class _Acceso extends StatelessWidget {
  const _Acceso({
    required this.titulo,
    required this.texto,
    required this.icono,
    required this.onTap,
  });
  final String titulo, texto;
  final IconData icono;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Semantics(
      button: true,
      label: '$titulo. $texto',
      excludeSemantics: true,
      child: SurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.all(Space.l),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: p.accent.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icono, color: p.accent, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: t.body(15, 650)),
                  Text(texto, style: t.secondary(12.5)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded, color: p.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }
}
