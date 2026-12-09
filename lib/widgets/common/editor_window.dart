import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Contenedor con aspecto de ventana de editor: tres puntos, pestaña centrada
/// y una etiqueta "● nombre" abajo a la izquierda.
class EditorWindow extends StatelessWidget {
  const EditorWindow({
    super.key,
    required this.tab,
    required this.child,
    this.footer,
    this.padding = const EdgeInsets.all(12),
  });
  final String tab;
  final String? footer;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final mono = context.type.mono(11);
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(Space.rWindow),
        border: Border.all(color: p.border),
        boxShadow: p.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 32,
            color: p.surfaceElevated,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(right: 5),
                          decoration: BoxDecoration(
                            color: p.textDisabled,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: p.border),
                  ),
                  child: Text(tab, style: mono),
                ),
              ],
            ),
          ),
          Padding(padding: padding, child: child),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: p.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(footer!, style: mono),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
