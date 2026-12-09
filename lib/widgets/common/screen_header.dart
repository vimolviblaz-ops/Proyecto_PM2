import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../effects/blinking_cursor.dart';
import 'highlight_title.dart';
import '../../screens/avisos.dart';

/// Indicador "01 / 05" con rayitas; la activa es más larga y de color acento.
class StepIndicator extends StatelessWidget {
  const StepIndicator({
    super.key,
    required this.current,
    required this.total,
    this.showNumbers = true,
  });
  final int current, total;
  final bool showNumbers;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    String two(int n) => n.toString().padLeft(2, '0');
    return Semantics(
      label: 'Paso $current de $total',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showNumbers) ...[
            Text(
              '${two(current)} / ${two(total)}',
              style: context.type.mono(12, 600).copyWith(color: p.textPrimary),
            ),
            const SizedBox(width: 10),
          ],
          for (var i = 1; i <= total; i++)
            AnimatedContainer(
              duration: motion(context, AppMotion.normal),
              curve: AppMotion.out,
              margin: const EdgeInsets.only(right: 4),
              width: i == current ? 28 : 18,
              height: 3,
              decoration: BoxDecoration(
                color: i == current ? p.accent : p.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}

/// Badge de marca: cuadradito con la letra y "abastozona_" en mono.
class BrandBadge extends StatelessWidget {
  const BrandBadge({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final mono = context.type.mono(12, 600).copyWith(color: p.textPrimary);
    return Semantics(
      label: 'AbastoZona',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: p.border),
              color: p.surface,
            ),
            child: Text(
              'A',
              style: mono.copyWith(color: p.accent, fontSize: 12),
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 8),
            Text('abastozona', style: mono),
            BlinkingCursor(style: mono.copyWith(color: p.accent)),
          ],
        ],
      ),
    );
  }
}

/// Encabezado común de pantalla.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.highlight,
    this.step,
    this.totalSteps = 5,
    this.leading,
    this.trailing,
    this.titleWidget,
    this.subtitle,
  });
  final String title;
  final String? highlight;
  final int? step;
  final int totalSteps;
  final Widget? leading, trailing, titleWidget, subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          ?leading,
          if (leading != null) const SizedBox(width: 8),
          Expanded(
            child: step == null
                ? const SizedBox.shrink()
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: StepIndicator(current: step!, total: totalSteps),
                  ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 200),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child:
                  trailing ??
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CampanaAvisos(),
                      SizedBox(width: 4),
                      BrandBadge(),
                    ],
                  ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      titleWidget ??
          Semantics(
            header: true,
            child: HighlightTitle(title, highlight: highlight),
          ),
      if (subtitle != null) ...[const SizedBox(height: 8), subtitle!],
    ],
  );
}
