import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Chip en forma de píldora. Al seleccionarlo, el relleno crece desde el
/// centro (180 ms) y el texto cambia de color. [onRemove] muestra una X.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.icon,
    this.dotColor,
    this.onRemove,
  });
  final String label;
  final bool selected;
  final VoidCallback? onTap, onRemove;
  final IconData? icon;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final dur = motion(context, const Duration(milliseconds: 180));
    final fg = selected ? p.onAccent : p.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          child: Container(
            constraints: const BoxConstraints(minHeight: 38),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: selected ? p.accent : p.border),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: AnimatedScale(
                    scale: selected ? 1 : 0,
                    duration: dur,
                    curve: AppMotion.out,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    8,
                    onRemove == null ? 14 : 6,
                    8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (dotColor != null) ...[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: selected ? p.onAccent : dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                      ],
                      if (icon != null) ...[
                        Icon(icon, size: 16, color: fg),
                        const SizedBox(width: 6),
                      ],
                      AnimatedDefaultTextStyle(
                        duration: dur,
                        style: t
                            .body(13, 500)
                            .copyWith(
                              color: selected ? p.onAccent : p.textPrimary,
                            ),
                        child: Text(label),
                      ),
                      if (onRemove != null)
                        InkResponse(
                          onTap: onRemove,
                          radius: 16,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: fg,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
