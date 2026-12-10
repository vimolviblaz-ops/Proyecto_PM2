import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../main.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_field.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/effects/marquee_text.dart';
import '../widgets/effects/micro.dart';
import '../widgets/effects/split_text.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'home_shell.dart';
import 'registro_screen.dart';

/// Inicio de sesión. La cuenta puede vivir solo en este celular (SQLite) o
/// en línea (API Comunidad con SQLite o Cloud Firestore).
///
/// En el celular: marca, cinta de insumos, resumen del día y formulario.
/// En pantallas de 900 px o más: la marca a la izquierda y el formulario a
/// la derecha.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _shakeEmail = ShakeController();
  final _shakePassword = ShakeController();
  int _modo = 0; // 0 dispositivo, 1 comunidad
  bool _busy = false;
  String? _errorEmail, _errorPassword, _errorGeneral;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _shakeEmail.dispose();
    _shakePassword.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    final state = AppScope.read(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _errorEmail = _errorPassword = _errorGeneral = null;
    });
    try {
      final usuario = _modo == 0
          ? await state.localAuth.iniciarSesion(_email.text, _password.text)
          : await state.comunidadAuth.iniciarSesion(
              _email.text,
              _password.text,
            );
      await _irAInicio(usuario);
    } on AuthException catch (e) {
      setState(() {
        switch (e.campo) {
          case 'email':
            _errorEmail = e.message;
            _shakeEmail.shake();
          case 'password':
            _errorPassword = e.message;
            _shakePassword.shake();
          default:
            _errorGeneral = e.message;
        }
      });
    } catch (_) {
      setState(
        () => _errorGeneral = 'No se pudo iniciar sesión. Intenta de nuevo.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _irAInicio(Usuario usuario) async {
    final state = AppScope.read(context);
    final nav = Navigator.of(context);
    final cargar = state.entrar(usuario);
    nav.pushAndRemoveUntil(appRoute(context, const HomeShell()), (_) => false);
    await cargar;
  }

  void _olvide() {
    final t = context.type;
    showModalBottomSheet<void>(
      context: context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('¿Olvidaste tu contraseña?', style: t.display(24)),
              const SizedBox(height: Space.m),
              Text(
                _modo == 0
                    ? 'Tu cuenta vive solo en este celular y la contraseña se guarda cifrada: nadie, ni siquiera la administración, puede leerla. Si no la recuerdas, crea una cuenta nueva con otro correo o pide a la administración que revise tu caso.'
                    : 'Escribe a la administración de AbastoZona desde el correo de tu cuenta. Por seguridad, la nueva contraseña se entrega solo a ese correo.',
                style: t.body(15),
              ),
              const SizedBox(height: Space.l),
              AppButton(label: 'Entendido', onPressed: () => Navigator.pop(c)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formulario(BuildContext context, {required bool ancho}) {
    final p = context.palette;
    final t = context.type;
    var i = ancho ? 0 : 3;
    Widget r(Widget w) => Reveal(index: i++, child: w);
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          r(
            Semantics(
              header: true,
              child: SplitText(
                'Bienvenido de vuelta',
                highlight: 'de vuelta',
                accent: p.accent,
                style: t.display(ancho ? 38 : 34),
              ),
            ),
          ),
          const SizedBox(height: Space.s),
          r(
            Text(
              ancho ? 'Entra para reportar, opinar y guardar tus zonas.' : 'Mira dónde hay gas, agua e insumos antes de salir de casa.',
              style: t.secondary(15),
            ),
          ),
          if (!ancho) ...[
            const SizedBox(height: Space.l),
            r(const _ResumenHoy()),
          ],
          const SizedBox(height: Space.xl),
          r(
            Segmented(
              value: _modo,
              onChanged: (v) => setState(() {
                _modo = v;
                _errorGeneral = null;
              }),
              options: const [
                ('Este celular', Icons.smartphone_outlined),
                ('En línea', Icons.cloud_outlined),
              ],
            ),
          ),
          const SizedBox(height: 8),
          r(
            Row(
              children: [
                Icon(
                  _modo == 0
                      ? Icons.check_circle_outline_rounded
                      : Icons.wifi_rounded,
                  size: 15,
                  color: _modo == 0 ? p.success : p.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _modo == 0 ? 'Funciona aunque no haya señal.' : 'La misma cuenta en el celular y en la web. Necesita internet.',
                    style: t.secondary(12.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.xl),
          r(
            AppField(
              label: 'Correo',
              controller: _email,
              hint: 'tu@correo.com',
              icon: Icons.alternate_email_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              error: _errorEmail,
              shake: _shakeEmail,
            ),
          ),
          const SizedBox(height: Space.l),
          r(
            AppField(
              label: 'Contraseña',
              controller: _password,
              password: true,
              hint: '••••••••',
              icon: Icons.lock_outline_rounded,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _entrar(),
              error: _errorPassword,
              shake: _shakePassword,
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _busy ? null : _olvide,
              child: Text(
                '¿Olvidaste tu contraseña?',
                style: t.body(13, 600).copyWith(color: p.accent),
              ),
            ),
          ),
          if (_errorGeneral != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                _errorGeneral!,
                style: t.secondary(13).copyWith(color: p.accentStrong),
              ),
            ),
            const SizedBox(height: Space.m),
          ],
          const SizedBox(height: Space.s),
          r(AppButton(label: 'Entrar', busy: _busy, onPressed: _entrar)),
          const SizedBox(height: Space.l),
          r(
            Row(
              children: [
                Expanded(child: Divider(color: p.border)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('o', style: t.secondary(13)),
                ),
                Expanded(child: Divider(color: p.border)),
              ],
            ),
          ),
          const SizedBox(height: Space.l),
          r(
            AppButton(
              label: 'Explorar sin cuenta',
              icon: Icons.explore_outlined,
              secondary: true,
              onPressed: _busy ? null : () => _irAInicio(Usuario.invitado),
            ),
          ),
          const SizedBox(height: Space.m),
          r(
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('¿No tienes cuenta?', style: t.secondary(14)),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => Navigator.push(
                          context,
                          appRoute(
                            context,
                            RegistroScreen(comunidad: _modo == 1),
                          ),
                        ),
                  child: Text(
                    'Regístrate',
                    style: t.body(14, 700).copyWith(color: p.accent),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      body: AppBackground(
        child: ancho
            ? Row(
                children: [
                  const Expanded(flex: 11, child: _PanelMarca()),
                  Expanded(
                    flex: 10,
                    child: SafeArea(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(Space.xxl),
                          child: MaxWidth(
                            width: 420,
                            child: _formulario(context, ancho: true),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    Space.screen,
                    Space.l,
                    Space.screen,
                    Space.xl,
                  ),
                  child: MaxWidth(
                    width: 460,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Reveal(index: 0, child: BrandBadge()),
                        const SizedBox(height: Space.l),
                        const Reveal(index: 1, child: _Cinta()),
                        const SizedBox(height: Space.xl),
                        _formulario(context, ancho: false),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Conteo de los puntos de ejemplo por estado (lo que verá al entrar).
(int, int, int, int) _conteo() {
  final puntos = crearDatosDemo();
  int n(String e) => puntos.where((p) => p.estado == e).length;
  return (n('Disponible'), n('Poco stock'), n('Agotado'), puntos.length);
}

/// Cinta de insumos que se mueve sola, como en las maquetas.
class _Cinta extends StatelessWidget {
  const _Cinta();
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final (disp, _, _, total) = _conteo();
    return ExcludeSemantics(
      child: Container(
        decoration: BoxDecoration(
          border: Border.symmetric(horizontal: BorderSide(color: p.border)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            SizedBox(
              height: 22,
              child: MarqueeText(
                items: const [
                  'GAS GLP',
                  'AGUA',
                  'ALIMENTOS',
                  'MEDICINAS',
                  'HIGIENE',
                ],
                style: t.hero(18).copyWith(color: p.textPrimary),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 16,
              child: MarqueeText(
                reverse: true,
                speed: 30,
                items: [
                  '$disp PUNTOS CON INSUMOS HOY',
                  '$total PUNTOS EN COCHABAMBA',
                  'FUNCIONA SIN CONEXIÓN',
                ],
                style: t.label(color: p.accent, size: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta "Hoy en Cochabamba" con la barra de estados.
class _ResumenHoy extends StatelessWidget {
  const _ResumenHoy({this.grande = false});
  final bool grande;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final (disp, poco, agot, total) = _conteo();
    Widget barra(int n, Color c) => Expanded(
      flex: n == 0 ? 1 : n,
      child: Container(height: 8, color: c),
    );
    return Semantics(
      label:
          'Hoy en Cochabamba: $disp disponibles, $poco con pocos insumos y $agot agotados, de $total puntos.',
      excludeSemantics: true,
      child: SurfaceCard(
        padding: EdgeInsets.all(grande ? Space.xl : Space.l),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PulseGlow(
                        color: p.success,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: p.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          t.caps('Hoy en Cochabamba'),
                          style: t.label(color: p.textPrimary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: Row(
                      children: [
                        barra(disp, p.success),
                        const SizedBox(width: 2),
                        barra(poco, p.warning),
                        const SizedBox(width: 2),
                        barra(agot, p.accentStrong),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$disp disponibles · $poco pocos · $agot agotados',
                    style: t.secondary(12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.m),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 72),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    Text('$total', style: t.number(grande ? 40 : 32)),
                    Text(t.caps('puntos'), style: t.label()),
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

/// Mitad izquierda del login en la web: marca, lema y resumen del día.
class _PanelMarca extends StatelessWidget {
  const _PanelMarca();
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final (disp, poco, agot, _) = _conteo();
    Widget dato(int n, String texto, Color c) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$n', style: t.number(44).copyWith(color: c)),
          const SizedBox(height: 4),
          Text(t.caps(texto), style: t.label()),
        ],
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: p.dark ? p.surface : p.surfaceMuted,
        border: Border(right: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BrandBadge(),
              const Spacer(),
              Reveal(
                index: 0,
                child: Text(
                  t.caps('Tu zona'),
                  style: t.hero(96).copyWith(color: p.accent, height: .9),
                ),
              ),
              const SizedBox(height: Space.l),
              Reveal(
                index: 1,
                child: Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Gas, agua e insumos,\n'),
                      TextSpan(
                        text: 'aunque no haya señal',
                        style: TextStyle(color: p.accent),
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                  style: t.display(40),
                ),
              ),
              const SizedBox(height: Space.xxl),
              Reveal(
                index: 2,
                child: Row(
                  children: [
                    dato(disp, 'disponibles', p.success),
                    dato(poco, 'pocos insumos', p.warning),
                    dato(agot, 'agotados', p.accentStrong),
                  ],
                ),
              ),
              const SizedBox(height: Space.xl),
              const Reveal(index: 3, child: _ResumenHoy(grande: true)),
              const Spacer(),
              const _Cinta(),
            ],
          ),
        ),
      ),
    );
  }
}
