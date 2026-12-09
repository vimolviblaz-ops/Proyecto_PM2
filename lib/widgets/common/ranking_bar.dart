import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Barra estilo ranking: título a la izquierda, número a la derecha y barra
/// de 10 px que se rellena de 0 al valor (700 ms, con [index] × 120 ms de
/// retraso) mientras el número cuenta hacia arriba.
class RankingBar extends StatelessWidget {
  const RankingBar({
    super.key,
    required this.label,
    required this.value,
    required this.max,
    this.color,
    this.index = 0,
    this.suffix = '',
    this.compact = false,
  });
  final String label;
  final int value, max;
  final Color? color;
  final int index;
  final String suffix;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final fill = color ?? p.accentStrong;
    final ratio = max == 0 ? 0.0 : value / max;
    return Semantics(
      label: '$label: $value$suffix',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: motion(context, Duration(milliseconds: 700 + index * 120)),
        curve: Interval(
          (index * 120) / (700 + index * 120),
          1,
          curve: AppMotion.out,
        ),
        builder: (context, v, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!compact)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: p.dark
                          ? t.mono(13, 600).copyWith(color: p.textPrimary)
                          : t.body(13, 700),
                    ),
                  ),
                  Text(
                    '${(value * v).round()}$suffix',
                    style: t.mono(13, 700).copyWith(color: fill),
                  ),
                ],
              ),
            if (!compact) const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: compact ? 6 : 10,
                child: Stack(
                  children: [
                    Positioned.fill(child: ColoredBox(color: p.surfaceMuted)),
                    FractionallySizedBox(
                      widthFactor: (ratio * v).clamp(0, 1),
                      child: Container(
                        decoration: BoxDecoration(
                          color: fill,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
