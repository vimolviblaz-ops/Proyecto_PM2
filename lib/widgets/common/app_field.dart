import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../effects/micro.dart';

/// Campo con etiqueta en MAYÚSCULAS encima, borde que pasa a acento al
/// enfocar, "shake" cuando hay error y mensaje en rojo ladrillo debajo.
class AppField extends StatefulWidget {
  const AppField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.error,
    this.password = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.shake,
    this.autofillHints,
    this.maxLines = 1,
    this.icon,
  });
  final String label;
  final String? hint, error;
  final TextEditingController controller;
  final bool password;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted, onChanged;
  final ShakeController? shake;
  final Iterable<String>? autofillHints;
  final int maxLines;
  final IconData? icon;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  bool _oculto = true;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    final field = TextField(
      controller: widget.controller,
      obscureText: widget.password && _oculto,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
      onChanged: widget.onChanged,
      autofillHints: widget.autofillHints,
      maxLines: widget.password ? 1 : widget.maxLines,
      style: t.body(15),
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: widget.icon == null ? null : Icon(widget.icon, size: 20),
        enabledBorder: widget.error == null
            ? null
            : OutlineInputBorder(
                borderRadius: BorderRadius.circular(Space.rButton),
                borderSide: BorderSide(color: p.accentStrong),
              ),
        suffixIcon: widget.password
            ? IconButton(
                tooltip: _oculto ? 'Mostrar contraseña' : 'Ocultar contraseña',
                icon: Icon(
                  _oculto
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                ),
                onPressed: () => setState(() => _oculto = !_oculto),
              )
            : null,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.caps(widget.label), style: t.label()),
        const SizedBox(height: 8),
        Semantics(
          label: widget.label,
          child: widget.shake == null
              ? field
              : Shake(controller: widget.shake!, child: field),
        ),
        AnimatedSize(
          duration: motion(context, AppMotion.fast),
          child: widget.error == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      widget.error!,
                      style: t.secondary(12.5).copyWith(color: p.accentStrong),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

/// Selector segmentado de dos opciones (p. ej. Dispositivo / Comunidad).
class Segmented extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final List<(String, IconData)> options;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(Space.rButton),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth / options.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: motion(context, AppMotion.normal),
                curve: AppMotion.out,
                left: w * value,
                top: 0,
                bottom: 0,
                width: w,
                child: Container(
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(Space.rButton - 3),
                    boxShadow: p.cardShadow,
                    border: p.dark ? Border.all(color: p.accent) : null,
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < options.length; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == value,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(Space.rButton),
                          onTap: () => onChanged(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  options[i].$2,
                                  size: 17,
                                  color: i == value
                                      ? p.accent
                                      : p.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    options[i].$1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t
                                        .body(13, 600)
                                        .copyWith(
                                          color: i == value
                                              ? p.textPrimary
                                              : p.textSecondary,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
