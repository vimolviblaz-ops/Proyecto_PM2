import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_field.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/effects/micro.dart';
import '../widgets/effects/split_text.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'home_shell.dart';
import 'registro_screen.dart';

/// Inicio de sesión. La cuenta puede vivir en el dispositivo (SQLite) o en
/// Comunidad (API con SQLite o Cloud Firestore).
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

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    var i = 0;
    Widget r(Widget w) => Reveal(index: i++, child: w);
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.screen),
              child: MaxWidth(
                width: 460,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      r(
                        ScreenHeader(
                          title: 'Bienvenido de vuelta',
                          titleWidget: Semantics(
                            header: true,
                            child: SplitText(
                              'Bienvenido de vuelta',
                              highlight: 'de vuelta',
                              accent: p.accent,
                              style: t.display(34),
                            ),
                          ),
                          subtitle: Text(
                            'Consulta dónde hay gas, agua e insumos en tu zona y avisa a tus vecinos.',
                            style: t.secondary(15),
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.xxl),
                      r(
                        Segmented(
                          value: _modo,
                          onChanged: (v) => setState(() {
                            _modo = v;
                            _errorGeneral = null;
                          }),
                          options: const [
                            ('En este dispositivo', Icons.smartphone_outlined),
                            ('Comunidad', Icons.cloud_outlined),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      r(
                        Text(
                          _modo == 0
                              ? 'Tu cuenta se guarda en el celular (SQLite) y funciona sin conexión.'
                              : 'Cuenta compartida en el servidor de Comunidad (Cloud Firestore). Necesita conexión.',
                          style: t.secondary(12.5),
                        ),
                      ),
                      const SizedBox(height: Space.xl),
                      r(
                        AppField(
                          label: 'Correo',
                          controller: _email,
                          hint: 'tu@correo.com',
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
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onSubmitted: (_) => _entrar(),
                          error: _errorPassword,
                          shake: _shakePassword,
                        ),
                      ),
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
                      r(
                        AppButton(
                          label: 'Entrar',
                          busy: _busy,
                          onPressed: _entrar,
                        ),
                      ),
                      const SizedBox(height: Space.l),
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
                                style: t
                                    .body(14, 700)
                                    .copyWith(color: p.accent),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Space.s),
                      r(
                        Center(
                          child: TextButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _irAInicio(Usuario.invitado),
                            icon: const Icon(Icons.explore_outlined, size: 18),
                            label: const Text('Explorar sin cuenta'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
