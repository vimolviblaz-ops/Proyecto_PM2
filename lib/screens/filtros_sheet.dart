import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/highlight_title.dart';
import '../widgets/common/pill_chip.dart';
import '../widgets/common/status_pill.dart';

/// Filtros por zona, insumo y estado en un panel inferior al 85 % de alto.
Future<void> mostrarFiltros(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  sheetAnimationStyle: AnimationStyle(
    duration: motion(context, AppMotion.route),
    curve: AppMotion.out,
  ),
  builder: (_) =>
      const FractionallySizedBox(heightFactor: .85, child: FiltrosSheet()),
);

class FiltrosSheet extends StatefulWidget {
  const FiltrosSheet({super.key});
  @override
  State<FiltrosSheet> createState() => _FiltrosSheetState();
}

class _FiltrosSheetState extends State<FiltrosSheet> {
  late final _state = AppScope.read(context);
  late String _zona = _state.zona, _tipo = _state.tipo, _estado = _state.estado;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    final n = _state.contarCon(zona: _zona, tipo: _tipo, estado: _estado);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              0,
              Space.screen,
              Space.l,
            ),
            children: [
              MaxWidth(
                width: 640,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const HighlightTitle(
                      'Filtra por lo que necesitas',
                      highlight: 'lo que necesitas',
                    ),
                    const SizedBox(height: Space.xxl),
                    const SectionLabel('Zona'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 10,
                      children: [
                        for (final z in zonas)
                          PillChip(
                            label: z == zonas.first ? 'Todas' : z,
                            selected: _zona == z,
                            onTap: () => setState(() => _zona = z),
                          ),
                      ],
                    ),
                    const SizedBox(height: Space.xxl),
                    const SectionLabel('Insumo'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 10,
                      children: [
                        for (final x in tipos)
                          PillChip(
                            label: x,
                            icon: iconoInsumo(x),
                            selected: _tipo == x,
                            onTap: () => setState(() => _tipo = x),
                          ),
                      ],
                    ),
                    const SizedBox(height: Space.xxl),
                    const SectionLabel('Estado'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 10,
                      children: [
                        PillChip(
                          label: 'Todos',
                          selected: _estado == 'Todos los estados',
                          onTap: () =>
                              setState(() => _estado = 'Todos los estados'),
                        ),
                        for (final e in estados)
                          PillChip(
                            label: etiquetaEstado(e),
                            dotColor: p.estado(e),
                            selected: _estado == e,
                            onTap: () => setState(() => _estado = e),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.s,
              Space.screen,
              Space.l,
            ),
            child: MaxWidth(
              width: 640,
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => setState(() {
                      _zona = zonas.first;
                      _tipo = tipos.first;
                      _estado = 'Todos los estados';
                    }),
                    child: const Text('Limpiar'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      label: 'Ver $n puntos',
                      excludeSemantics: true,
                      child: FilledButton(
                        onPressed: () {
                          _state.filtrar(
                            zona: _zona,
                            tipo: _tipo,
                            estado: _estado,
                          );
                          Navigator.pop(context);
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Ver ',
                              style: t.button().copyWith(color: p.onAccent),
                            ),
                            AnimatedSwitcher(
                              duration: motion(context, AppMotion.normal),
                              transitionBuilder: (child, a) {
                                final entra = child.key == ValueKey(n);
                                return ClipRect(
                                  child: SlideTransition(
                                    position: Tween(
                                      begin: Offset(0, entra ? 1 : -1),
                                      end: Offset.zero,
                                    ).animate(a),
                                    child: FadeTransition(
                                      opacity: a,
                                      child: child,
                                    ),
                                  ),
                                );
                              },
                              child: Text(
                                '$n',
                                key: ValueKey(n),
                                style: t.button().copyWith(color: p.onAccent),
                              ),
                            ),
                            Text(
                              n == 1 ? ' punto' : ' puntos',
                              style: t.button().copyWith(color: p.onAccent),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
