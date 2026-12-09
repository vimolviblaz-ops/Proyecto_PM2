import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/pill_chip.dart';
import '../widgets/common/ranking_bar.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/status_pill.dart';
import '../widgets/effects/micro.dart';
import '../widgets/effects/scramble_text.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'home_shell.dart';
import 'inicio_screen.dart' show haceCuantoTexto;
import 'requiere_cuenta.dart';

/// Zonas favoritas guardadas en el dispositivo para consultarlas sin señal.
class FavoritasScreen extends StatefulWidget {
  const FavoritasScreen({super.key});
  @override
  State<FavoritasScreen> createState() => _FavoritasScreenState();
}

class _FavoritasScreenState extends State<FavoritasScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _giro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _sync = false;

  @override
  void dispose() {
    _giro.dispose();
    super.dispose();
  }

  Future<void> _sincronizar() async {
    final state = AppScope.read(context);
    setState(() => _sync = true);
    if (!reducirMovimiento(context)) _giro.repeat();
    try {
      await state.sincronizar();
    } finally {
      _giro.stop();
      _giro.value = 0;
      if (mounted) setState(() => _sync = false);
    }
  }

  Future<void> _quitar(String zona) async {
    final state = AppScope.read(context);
    HapticFeedback.lightImpact();
    try {
      await state.toggleFavorita(zona);
      if (!mounted) return;
      mostrarMensaje(
        context,
        '$zona quitada de tus zonas',
        accion: 'Deshacer',
        onAccion: () => state.toggleFavorita(zona),
      );
    } catch (_) {
      if (mounted) mostrarMensaje(context, 'No se pudo quitar la zona.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.type;
    final favoritas = zonas.where(state.favoritas.contains).toList();
    final sugeridas = zonas
        .skip(1)
        .where((z) => !state.favoritas.contains(z))
        .toList();

    return TabScroll(
      onRefresh: _sincronizar,
      children: [
        const ScreenHeader(
          step: 4,
          title: 'Tus zonas, aunque no haya señal',
          highlight: 'aunque no haya señal',
        ),
        const SizedBox(height: Space.xl),
        _BannerConexion(online: state.enLinea && !state.desdeCache),
        const SizedBox(height: Space.l),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 150),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.caps('Última sincronización'), style: t.label()),
                  const SizedBox(height: 4),
                  ScrambleText(
                    haceCuantoTexto(state.ultimaSync),
                    style: t
                        .mono(15, 700)
                        .copyWith(color: context.palette.textPrimary),
                  ),
                  if (state.pendientes > 0)
                    Text(
                      '${state.pendientes} reporte(s) en cola',
                      style: t
                          .mono(12)
                          .copyWith(color: context.palette.warning),
                    ),
                ],
              ),
            ),
            OutlinedButton(
              onPressed: _sync ? null : _sincronizar,
              style: OutlinedButton.styleFrom(
                backgroundColor: context.palette.surface,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RotationTransition(
                    turns: _giro,
                    child: Icon(
                      Icons.sync_rounded,
                      size: 19,
                      color: context.palette.accent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _sync ? 'Sincronizando…' : 'Sincronizar ahora',
                      style: t.button().copyWith(
                        color: context.palette.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xl),
        if (favoritas.isEmpty)
          const _Vacio()
        else
          for (final (i, z) in favoritas.indexed)
            Dismissible(
              key: ValueKey('fav-$z'),
              direction: DismissDirection.endToStart,
              resizeDuration: motion(
                context,
                const Duration(milliseconds: 250),
              ),
              onDismissed: (_) => _quitar(z),
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: context.palette.accentStrong.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(Space.rCard),
                ),
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: context.palette.accentStrong,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Reveal(
                  index: i,
                  child: _ZonaCard(zona: z, onQuitar: () => _quitar(z)),
                ),
              ),
            ),
        if (sugeridas.isNotEmpty) ...[
          const SizedBox(height: Space.xl),
          const SectionLabel('Guardar otra zona'),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: [
              for (final z in sugeridas)
                PillChip(
                  label: z,
                  icon: Icons.add_rounded,
                  selected: false,
                  onTap: () async {
                    HapticFeedback.lightImpact();
                    if (!await exigirCuenta(context, 'guardar zonas')) return;
                    try {
                      await state.toggleFavorita(z);
                    } catch (_) {
                      if (context.mounted) {
                        mostrarMensaje(context, 'No se pudo guardar la zona.');
                      }
                    }
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _BannerConexion extends StatelessWidget {
  const _BannerConexion({required this.online});
  final bool online;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final state = AppScope.of(context);
    final color = online ? p.success : p.textDisabled;
    final texto = online
        ? 'en línea'
        : 'sin conexión · datos de ${haceCuantoTexto(state.ultimaSync)}';
    return AnimatedSize(
      duration: motion(context, const Duration(milliseconds: 250)),
      child: AnimatedSwitcher(
        duration: motion(context, const Duration(milliseconds: 250)),
        child: Container(
          key: ValueKey(online),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(Space.rButton),
            border: Border.all(color: p.border),
          ),
          child: Semantics(
            liveRegion: true,
            label: 'Conexión: $texto',
            excludeSemantics: true,
            child: Row(
              children: [
                PulseGlow(
                  color: color,
                  enabled: online,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    texto,
                    style: t.mono(12.5, 600).copyWith(color: p.textPrimary),
                  ),
                ),
                Text(
                  state.esComunidad ? 'comunidad' : 'sqlite local',
                  style: t.mono(11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ZonaCard extends StatelessWidget {
  const _ZonaCard({required this.zona, required this.onQuitar});
  final String zona;
  final VoidCallback onQuitar;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final resumen = state.resumen(zona);
    final total = state.deZona(zona).length;
    return SurfaceCard(
      onTap: () {
        state.filtrar(zona: zona);
        HomeShell.of(context)?.irA('Puntos');
      },
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: p.accent.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  t.caps('Guardada'),
                  style: t.label(color: p.accent),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Quitar $zona',
                onPressed: onQuitar,
                icon: Icon(Icons.favorite_rounded, color: p.accent, size: 20),
              ),
            ],
          ),
          Text(zona, style: t.cardTitle(22)),
          Text('$total puntos guardados', style: t.secondary(13)),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final (k, e) in estados.indexed) ...[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RankingBar(
                        label: e,
                        value: resumen[e]!,
                        max: total == 0 ? 1 : total,
                        color: p.estado(e),
                        index: k,
                        compact: true,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${resumen[e]} ${etiquetaEstado(e).toLowerCase()}',
                        style: t.mono(11),
                      ),
                    ],
                  ),
                ),
                if (k < 2) const SizedBox(width: 10),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Vacio extends StatelessWidget {
  const _Vacio();
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: p.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.wifi_off_rounded,
              size: 38,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Aún no guardas '),
                TextSpan(
                  text: 'ninguna zona',
                  style: TextStyle(color: p.accent),
                ),
              ],
            ),
            style: t.display(24),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Guarda tu barrio para ver sus puntos aunque no tengas señal.',
            style: t.secondary(14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          AppButton(
            label: 'Explorar puntos',
            expand: false,
            onPressed: () => HomeShell.of(context)?.irA('Puntos'),
          ),
        ],
      ),
    );
  }
}
