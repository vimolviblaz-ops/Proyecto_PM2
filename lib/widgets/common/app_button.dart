import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../effects/micro.dart';

/// Botón primario (relleno de acento) o secundario (contorno) de 52 px.
/// Mientras [busy], muestra tres puntos que rebotan.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.secondary = false,
    this.expand = true,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy, secondary, expand;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = secondary ? p.textPrimary : p.onAccent;
    final content = AnimatedSwitcher(
      duration: motion(context, AppMotion.fast),
      child: busy
          ? BouncingDots(key: const ValueKey('dots'), color: fg)
          : Row(
              key: const ValueKey('label'),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 19, color: fg),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.button().copyWith(color: fg),
                  ),
                ),
              ],
            ),
    );
    final action = busy ? null : onPressed;
    final button = secondary
        ? OutlinedButton(onPressed: action, child: content)
        : FilledButton(
            onPressed: action,
            style: FilledButton.styleFrom(
              disabledBackgroundColor: busy ? p.accent : p.surfaceMuted,
            ),
            child: content,
          );
    return Semantics(
      button: true,
      label: busy ? '$label, procesando' : null,
      child: PressScale(
        enabled: action != null,
        child: expand
            ? SizedBox(width: double.infinity, child: button)
            : button,
      ),
    );
  }
}
