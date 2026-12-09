import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../main.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_field.dart';
import '../widgets/common/highlight_title.dart';
import '../widgets/common/pill_chip.dart';
import '../widgets/common/ranking_bar.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/sticker.dart';
import '../widgets/effects/micro.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'home_shell.dart';

/// Registro en dos pasos: 1 datos, 2 zona principal.
class RegistroScreen extends StatefulWidget {
  const RegistroScreen({super.key, this.comunidad = false});
  final bool comunidad;
  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  final _nombre = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmar = TextEditingController();
  final _shake = ShakeController();
  late bool _comunidad = widget.comunidad;
  int _paso = 1;
  String _zona = '';
  String _rol = Rol.ciudadano;
  bool _busy = false, _listo = false;
  final _errores = <String, String>{};
  String? _errorGeneral;

  int get _minPassword => _comunidad ? 10 : 8;

  @override
  void dispose() {
    for (final c in [_nombre, _email, _password, _confirmar]) {
      c.dispose();
    }
    _shake.dispose();
    super.dispose();
  }

  void _siguiente() {
    _errores.clear();
    try {
      validarRegistro(
        nombre: _nombre.text,
        email: _email.text,
        password: _password.text,
        minPassword: _minPassword,
      );
      if (_password.text != _confirmar.text) {
        throw const AuthException(
          'Las contraseñas no coinciden.',
          campo: 'confirmar',
        );
      }
      HapticFeedback.lightImpact();
      FocusScope.of(context).unfocus();
      setState(() => _paso = 2);
    } on AuthException catch (e) {
      setState(() => _errores[e.campo ?? 'nombre'] = e.message);
      _shake.shake();
    }
  }

  Future<void> _crear() async {
    if (_zona.isEmpty) {
      setState(() => _errorGeneral = 'Elige tu zona principal.');
      return;
    }
    final state = AppScope.read(context);
    setState(() {
      _busy = true;
      _errorGeneral = null;
    });
    try {
      final datos = (
        nombre: _nombre.text,
        email: _email.text,
        password: _password.text,
        zona: _zona,
      );
      final usuario = _comunidad
          ? await state.comunidadAuth.registrar(
              nombre: datos.nombre,
              email: datos.email,
              password: datos.password,
              zona: datos.zona,
            )
          : await state.localAuth.registrar(
              nombre: datos.nombre,
              email: datos.email,
              password: datos.password,
              zona: datos.zona,
              rol: _rol,
            );
      HapticFeedback.lightImpact();
      if (!mounted) return;
      final espera = motion(context, const Duration(milliseconds: 1100));
      setState(() => _listo = true);
      final cargar = state.entrar(usuario);
      await Future.delayed(espera);
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushAndRemoveUntil(appRoute(context, const HomeShell()), (_) => false);
      await cargar;
    } on AuthException catch (e) {
      setState(() {
        _errorGeneral = e.message;
        if (e.campo == 'email') {
          _paso = 1;
          _errores['email'] = e.message;
        }
      });
    } catch (_) {
      setState(() => _errorGeneral = 'No se pudo crear la cuenta.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final fuerza = fuerzaPassword(_password.text);
    return PopScope(
      canPop: _paso == 1 && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _paso == 2 && !_busy) setState(() => _paso = 1);
      },
      child: Scaffold(
        body: AppBackground(
          child: SafeArea(
            child: Stack(
              fit: StackFit.expand,
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.all(Space.screen),
                  child: MaxWidth(
                    width: 460,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ScreenHeader(
                          title: 'Crea tu cuenta',
                          step: _paso,
                          totalSteps: 2,
                          leading: IconButton(
                            tooltip: 'Volver',
                            onPressed: _busy
                                ? null
                                : () => _paso == 2
                                      ? setState(() => _paso = 1)
                                      : Navigator.maybePop(context),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          titleWidget: AnimatedSwitcher(
                            duration: motion(context, AppMotion.route),
                            reverseDuration: motion(
                              context,
                              const Duration(milliseconds: 200),
                            ),
                            switchInCurve: AppMotion.out,
                            transitionBuilder: (child, a) {
                              final entrando = child.key == ValueKey(_paso);
                              return FadeTransition(
                                opacity: a,
                                child: SlideTransition(
                                  position: Tween(
                                    begin: Offset(0, entrando ? .4 : -.4),
                                    end: Offset.zero,
                                  ).animate(a),
                                  child: child,
                                ),
                              );
                            },
                            child: Align(
                              key: ValueKey(_paso),
                              alignment: Alignment.centerLeft,
                              child: Semantics(
                                header: true,
                                child: _paso == 1
                                    ? const HighlightTitle(
                                        'Crea tu cuenta',
                                        highlight: 'cuenta',
                                      )
                                    : const HighlightTitle(
                                        'Elige tu zona principal',
                                        highlight: 'zona',
                                      ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: Space.xl),
                        if (_paso == 1)
                          ..._paso1(t, p, fuerza)
                        else
                          ..._paso2(t),
                        if (_errorGeneral != null) ...[
                          const SizedBox(height: Space.m),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _errorGeneral!,
                              style: t
                                  .secondary(13)
                                  .copyWith(color: p.accentStrong),
                            ),
                          ),
                        ],
                        const SizedBox(height: Space.xl),
                        AppButton(
                          label: _paso == 1 ? 'Continuar' : 'Crear cuenta',
                          busy: _busy,
                          onPressed: _listo
                              ? null
                              : (_paso == 1 ? _siguiente : _crear),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_listo)
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: Center(child: Sticker('¡Listo!', size: 44)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _paso1(AppType t, Palette p, double fuerza) {
    var i = 0;
    Widget r(Widget w) => Reveal(index: i++, child: w);
    return [
      r(
        Segmented(
          value: _comunidad ? 1 : 0,
          onChanged: (v) => setState(() => _comunidad = v == 1),
          options: const [
            ('En este dispositivo', Icons.smartphone_outlined),
            ('Comunidad', Icons.cloud_outlined),
          ],
        ),
      ),
      if (!_comunidad) ...[
        const SizedBox(height: Space.l),
        r(
          Row(
            children: [
              for (final (k, o) in const [
                (
                  Rol.ciudadano,
                  'Soy comprador',
                  'Busco insumos, reporto y opino',
                  Icons.shopping_bag_outlined,
                ),
                (
                  Rol.negocio,
                  'Tengo un negocio',
                  'Publico mi tienda y su stock',
                  Icons.storefront_outlined,
                ),
              ].indexed) ...[
                if (k > 0) const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    selected: _rol == o.$1,
                    button: true,
                    child: SurfaceCard(
                      borderColor: _rol == o.$1 ? p.accent : null,
                      padding: const EdgeInsets.all(12),
                      onTap: () => setState(() => _rol = o.$1),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            o.$4,
                            color: _rol == o.$1 ? p.accent : p.textSecondary,
                          ),
                          const SizedBox(height: 6),
                          Text(o.$2, style: t.body(14, 700)),
                          Text(o.$3, style: t.secondary(12)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
      const SizedBox(height: Space.l),
      r(
        AppField(
          label: 'Nombre',
          controller: _nombre,
          hint: 'Ana Rojas',
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          error: _errores['nombre'],
          shake: _errores.containsKey('nombre') ? _shake : null,
        ),
      ),
      const SizedBox(height: Space.l),
      r(
        AppField(
          label: 'Correo',
          controller: _email,
          hint: 'tu@correo.com',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          error: _errores['email'],
          shake: _errores.containsKey('email') ? _shake : null,
        ),
      ),
      const SizedBox(height: Space.l),
      r(
        AppField(
          label: 'Contraseña',
          controller: _password,
          password: true,
          hint: 'Mínimo $_minPassword caracteres',
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: (_) => setState(() {}),
          error: _errores['password'],
          shake: _errores.containsKey('password') ? _shake : null,
        ),
      ),
      const SizedBox(height: 10),
      r(
        TweenAnimationBuilder<Color?>(
          tween: ColorTween(
            end: fuerza < .4
                ? p.accentStrong
                : fuerza < .7
                ? p.warning
                : p.success,
          ),
          duration: motion(context, AppMotion.normal),
          builder: (context, color, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: fuerza),
                  duration: motion(context, AppMotion.normal),
                  curve: AppMotion.out,
                  builder: (context, v, _) => LinearProgressIndicator(
                    value: v,
                    minHeight: 8,
                    color: color,
                    backgroundColor: p.surfaceMuted,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                t.caps(
                  _password.text.isEmpty
                      ? 'Fuerza de la contraseña'
                      : fuerza < .4
                      ? 'Débil'
                      : fuerza < .7
                      ? 'Aceptable'
                      : 'Fuerte',
                ),
                style: t.label(color: _password.text.isEmpty ? null : color),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: Space.l),
      r(
        AppField(
          label: 'Confirmar contraseña',
          controller: _confirmar,
          password: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _siguiente(),
          error: _errores['confirmar'],
          shake: _errores.containsKey('confirmar') ? _shake : null,
        ),
      ),
    ];
  }

  List<Widget> _paso2(AppType t) => [
    Reveal(
      child: Text(
        'La usaremos para mostrarte primero los puntos de tu barrio. Puedes cambiarla después en tu perfil.',
        style: t.secondary(15),
      ),
    ),
    const SizedBox(height: Space.xl),
    const Reveal(index: 1, child: SectionLabel('Zona')),
    Reveal(
      index: 2,
      child: Wrap(
        spacing: 8,
        runSpacing: 10,
        children: [
          for (final z in zonas.skip(1))
            PillChip(
              label: z,
              selected: _zona == z,
              icon: Icons.place_outlined,
              onTap: () => setState(() {
                _zona = z;
                _errorGeneral = null;
              }),
            ),
        ],
      ),
    ),
    const SizedBox(height: Space.xl),
    Reveal(
      index: 3,
      child: RankingBar(
        label: 'Perfil completado',
        value: _zona.isEmpty ? 50 : 100,
        max: 100,
        suffix: ' %',
        color: _zona.isEmpty ? context.palette.accent : context.palette.success,
      ),
    ),
  ];
}
