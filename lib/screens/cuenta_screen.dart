import 'package:material_ui/material_ui.dart';

import '../database/http_abasto_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';

class CuentaScreen extends StatefulWidget {
  const CuentaScreen({
    super.key,
    required this.repository,
    this.registroInicial = false,
  });
  final bool registroInicial;
  final HttpAbastoRepository repository;
  @override
  State<CuentaScreen> createState() => _CuentaScreenState();
}

class _CuentaScreenState extends State<CuentaScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController(),
      _email = TextEditingController(),
      _password = TextEditingController();
  late bool _registro = widget.registroInicial;
  bool _busy = false, _ocultar = true;
  String? _error;
  @override
  void dispose() {
    _nombre.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.autenticar(
        email: _email.text,
        password: _password.text,
        nombre: _registro ? _nombre.text : null,
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo iniciar sesión. Intenta de nuevo.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: appDarkTheme(),
    child: PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _formulario(context)),
                  const Padding(
                    padding: EdgeInsets.only(top: 8, right: 10),
                    child: RotatedBox(
                      quarterTurns: 1,
                      child: Wordmark(size: 11, color: Color(0xFF6B6965)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _formulario(BuildContext context) => AutofillGroup(
    child: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 12, 24),
        children: [
          Text(
            _registro ? 'CREA TU CUENTA' : 'INICIA SESIÓN',
            style: capsStyle(
              size: 20,
              color: Colors.white,
              weight: FontWeight.w600,
            ).copyWith(letterSpacing: 1.6),
          ),
          const SizedBox(height: 10),
          Text(
            _registro
                ? 'Construyamos un barrio informado.'
                : 'Qué bueno verte de nuevo.',
            style: const TextStyle(color: Color(0xFFCFCDC8), fontSize: 15),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tu cuenta permite registrar puntos, compartir disponibilidad y conservar tus zonas favoritas.',
            style: TextStyle(
              color: Color(0xFF8D8B86),
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 22),
          if (_registro) ...[
            TextFormField(
              controller: _nombre,
              enabled: !_busy,
              autofillHints: const [AutofillHints.name],
              textInputAction: TextInputAction.next,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Nombre'),
              validator: (v) => (v?.trim().length ?? 0) < 2
                  ? 'Escribe tu nombre (al menos 2 caracteres).'
                  : null,
            ),
            const SizedBox(height: 8),
          ],
          TextFormField(
            controller: _email,
            enabled: !_busy,
            autofillHints: const [AutofillHints.email],
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Correo electrónico'),
            validator: (v) =>
                RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v?.trim() ?? '')
                ? null
                : 'Escribe un correo válido.',
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _password,
            enabled: !_busy,
            obscureText: _ocultar,
            autofillHints: [
              _registro ? AutofillHints.newPassword : AutofillHints.password,
            ],
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) {
              if (!_busy) _submit();
            },
            decoration: InputDecoration(
              labelText: 'Contraseña',
              helperText: _registro ? 'Entre 10 y 128 caracteres.' : null,
              suffixIcon: IconButton(
                tooltip: _ocultar ? 'Mostrar contraseña' : 'Ocultar contraseña',
                onPressed: () => setState(() => _ocultar = !_ocultar),
                icon: Icon(
                  _ocultar
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: const Color(0xFFA9A7A2),
                ),
              ),
            ),
            validator: (v) =>
                (v?.trim().length ?? 0) < (_registro ? 10 : 1) ||
                    (v?.length ?? 0) > 128
                ? (_registro
                      ? 'Usa entre 10 y 128 caracteres.'
                      : 'Escribe tu contraseña.')
                : null,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _registro = !_registro;
                      _error = null;
                      _form.currentState?.reset();
                    }),
              child: Text(
                _registro ? 'Ya tengo una cuenta' : 'Crear una cuenta',
                style: const TextStyle(
                  fontSize: 12,
                  letterSpacing: .2,
                  decoration: TextDecoration.underline,
                  decorationColor: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(
              _busy
                  ? 'CONECTANDO…'
                  : _registro
                  ? 'CREAR CUENTA'
                  : 'CONTINUAR',
            ),
          ),
          const SizedBox(height: 40),
          OutlinedButton(
            onPressed: _busy ? null : () => Navigator.pop(context, false),
            child: const Text('EXPLORAR COMO INVITADO'),
          ),
          const SizedBox(height: 16),
          const Text(
            'La sesión se mantiene mientras la aplicación está abierta. Tu información queda guardada en el servicio.',
            style: TextStyle(
              color: Color(0xFF8D8B86),
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ],
      ),
    ),
  );
}
