import 'package:material_ui/material_ui.dart';

import '../data/contrato_texto.dart';
import '../main.dart';
import '../models/cuenta.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';
import '../services/contrato_pdf.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_field.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/cuenta/firma_pad.dart';
import '../widgets/effects/micro.dart';
import '../widgets/effects/staggered_entrance.dart';

/// Pantalla secundaria de «Mi cuenta»: botón de volver, título y lista.
class PantallaCuenta extends StatelessWidget {
  const PantallaCuenta({
    super.key,
    required this.titulo,
    required this.resalte,
    required this.children,
    this.subtitulo,
    this.ancho = 720,
  });
  final String titulo, resalte;
  final String? subtitulo;
  final List<Widget> children;
  final double ancho;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AppBackground(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.l,
            Space.screen,
            Space.xxl,
          ),
          children: [
            MaxWidth(
              width: ancho,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ScreenHeader(
                    title: titulo,
                    highlight: resalte,
                    leading: IconButton(
                      tooltip: 'Volver',
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    trailing: const SizedBox.shrink(),
                    subtitle: subtitulo == null
                        ? null
                        : Text(subtitulo!, style: context.type.secondary(14)),
                  ),
                  const SizedBox(height: Space.xl),
                  ...children,
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ------------------------------------------------------ datos personales

/// Editar los datos personales (y los legales de la tienda).
class DatosPersonalesScreen extends StatefulWidget {
  const DatosPersonalesScreen({super.key});
  @override
  State<DatosPersonalesScreen> createState() => _DatosPersonalesScreenState();
}

class _DatosPersonalesScreenState extends State<DatosPersonalesScreen> {
  late final PerfilPersonal _p = AppScope.read(context).perfil;
  late final _nombre = TextEditingController(
    text: _p.nombreCompleto.isEmpty
        ? AppScope.read(context).usuario!.nombre
        : _p.nombreCompleto,
  );
  late final _ci = TextEditingController(text: _p.ci);
  late final _tel = TextEditingController(text: _p.telefono);
  late final _dir = TextEditingController(text: _p.direccion);
  late final _emer = TextEditingController(text: _p.emergencia);
  late final _razon = TextEditingController(text: _p.tienda.razonSocial);
  late final _nit = TextEditingController(text: _p.tienda.nit);
  late final _lic = TextEditingController(text: _p.tienda.licencia);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_nombre, _ci, _tel, _dir, _emer, _razon, _nit, _lic]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    final state = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await state.guardarPerfil(
        _p.copyWith(
          nombreCompleto: _nombre.text.trim(),
          ci: _ci.text,
          telefono: _tel.text,
          direccion: _dir.text.trim(),
          emergencia: _emer.text.trim(),
          tienda: DatosTienda(
            razonSocial: _razon.text.trim(),
            nit: _nit.text.trim(),
            licencia: _lic.text.trim(),
          ),
        ),
      );
      if (!mounted) return;
      mostrarMensaje(context, 'Datos guardados');
      Navigator.pop(context);
    } on ArgumentError catch (e) {
      setState(() => _error = '${e.message}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    Widget campo(
      String label,
      TextEditingController c, {
      String? hint,
      IconData? icon,
      TextInputType? teclado,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: Space.l),
      child: AppField(
        label: label,
        controller: c,
        hint: hint,
        icon: icon,
        keyboardType: teclado,
        textInputAction: TextInputAction.next,
      ),
    );
    return PantallaCuenta(
      titulo: 'Datos personales',
      resalte: 'personales',
      subtitulo: state.requiereContrato
          ? 'Se usan en tu contrato. Solo los ve la administración.'
          : 'Solo los ves tú. El celular sirve para que una tienda o la administración te contacte.',
      children: [
        campo('Nombre completo', _nombre, icon: Icons.badge_outlined),
        campo(
          'Carnet de identidad',
          _ci,
          hint: '8456123 CB',
          icon: Icons.credit_card_rounded,
        ),
        campo(
          'Celular / WhatsApp',
          _tel,
          hint: '71234567',
          icon: Icons.phone_iphone_rounded,
          teclado: TextInputType.phone,
        ),
        campo(
          'Dirección',
          _dir,
          hint: 'Calle, número y zona',
          icon: Icons.home_outlined,
        ),
        campo(
          'Contacto de emergencia',
          _emer,
          hint: 'Nombre · celular',
          icon: Icons.emergency_outlined,
        ),
        if (state.esNegocio) ...[
          const SizedBox(height: Space.s),
          const SectionLabel('Datos legales de la tienda'),
          campo('Razón social', _razon, icon: Icons.storefront_outlined),
          campo(
            'NIT',
            _nit,
            icon: Icons.receipt_long_outlined,
            teclado: TextInputType.number,
          ),
          campo(
            'Licencia de funcionamiento',
            _lic,
            hint: 'N.º de la Alcaldía',
            icon: Icons.verified_outlined,
          ),
        ],
        if (_error != null) ...[
          Text(_error!, style: t.secondary(13).copyWith(color: p.accentStrong)),
          const SizedBox(height: Space.m),
        ],
        AppButton(label: 'Guardar datos', busy: _busy, onPressed: _guardar),
      ],
    );
  }
}

// ---------------------------------------------------------- contraseña

class CambiarPasswordScreen extends StatefulWidget {
  const CambiarPasswordScreen({super.key});
  @override
  State<CambiarPasswordScreen> createState() => _CambiarPasswordScreenState();
}

class _CambiarPasswordScreenState extends State<CambiarPasswordScreen> {
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _repite = TextEditingController();
  final _shake = ShakeController();
  bool _busy = false;
  String? _errActual, _errNueva, _errRepite, _error;

  @override
  void dispose() {
    for (final c in [_actual, _nueva, _repite]) {
      c.dispose();
    }
    _shake.dispose();
    super.dispose();
  }

  Future<void> _cambiar() async {
    final state = AppScope.read(context);
    setState(() => _errActual = _errNueva = _errRepite = _error = null);
    if (_nueva.text != _repite.text) {
      setState(() => _errRepite = 'Las contraseñas no coinciden.');
      return;
    }
    setState(() => _busy = true);
    try {
      await state.cambiarPassword(_actual.text, _nueva.text);
      if (!mounted) return;
      mostrarMensaje(context, 'Contraseña cambiada');
      Navigator.pop(context);
    } on AuthException catch (e) {
      setState(() {
        if (e.campo == 'actual') {
          _errActual = e.message;
          _shake.shake();
        } else if (e.campo == 'nueva') {
          _errNueva = e.message;
        } else {
          _error = e.message;
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final comunidad = AppScope.of(context).esComunidad;
    final fuerza = fuerzaPassword(_nueva.text);
    final (texto, color) = fuerza < .4
        ? ('Débil', p.accentStrong)
        : fuerza < .75
        ? ('Aceptable', p.warning)
        : ('Fuerte', p.success);
    return PantallaCuenta(
      titulo: 'Cambiar contraseña',
      resalte: 'contraseña',
      subtitulo: comunidad
          ? 'Al cambiarla se cierra tu sesión en los demás dispositivos.'
          : 'Tu contraseña se guarda cifrada en este celular.',
      children: [
        AppField(
          label: 'Contraseña actual',
          controller: _actual,
          password: true,
          error: _errActual,
          shake: _shake,
          autofillHints: const [AutofillHints.password],
        ),
        const SizedBox(height: Space.l),
        AppField(
          label: 'Contraseña nueva',
          controller: _nueva,
          password: true,
          error: _errNueva,
          onChanged: (_) => setState(() {}),
          autofillHints: const [AutofillHints.newPassword],
        ),
        const SizedBox(height: Space.s),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: _nueva.text.isEmpty ? 0 : fuerza,
                  minHeight: 6,
                  color: color,
                  backgroundColor: p.surfaceMuted,
                ),
              ),
            ),
            const SizedBox(width: Space.m),
            Text(
              _nueva.text.isEmpty ? '' : texto,
              style: t.secondary(12.5).copyWith(color: color),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Al menos ${comunidad ? 10 : 8} caracteres, con letras y un número.',
          style: t.secondary(12.5),
        ),
        const SizedBox(height: Space.l),
        AppField(
          label: 'Repite la contraseña nueva',
          controller: _repite,
          password: true,
          error: _errRepite,
          onSubmitted: (_) => _cambiar(),
        ),
        if (_error != null) ...[
          const SizedBox(height: Space.m),
          Text(_error!, style: t.secondary(13).copyWith(color: p.accentStrong)),
        ],
        const SizedBox(height: Space.xl),
        AppButton(
          label: 'Cambiar contraseña',
          icon: Icons.lock_reset_rounded,
          busy: _busy,
          onPressed: _cambiar,
        ),
      ],
    );
  }
}

// ------------------------------------------------------------ contrato

String fechaCorta(DateTime f) =>
    '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}';

/// Contrato de afiliación: lectura, firma con el dedo y exportación a PDF.
class ContratoScreen extends StatefulWidget {
  const ContratoScreen({super.key, this.contrato});

  /// Para que el administrador vea el contrato de otra cuenta.
  final Contrato? contrato;
  @override
  State<ContratoScreen> createState() => _ContratoScreenState();
}

class _ContratoScreenState extends State<ContratoScreen> {
  final _firma = FirmaController();
  bool _acepto = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _firma.dispose();
    super.dispose();
  }

  Future<void> _firmar() async {
    final state = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final c = await state.firmarContrato([
        for (final t in _firma.trazos) List.of(t),
      ]);
      if (mounted) {
        mostrarMensaje(context, 'Contrato ${c.numero} firmado');
      }
    } on StateError catch (e) {
      setState(() => _error = e.message);
    } on ArgumentError catch (e) {
      setState(() => _error = '${e.message}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportar(Contrato c, {bool imprimir = false}) async {
    try {
      if (imprimir) {
        await imprimirContrato(c);
      } else {
        await compartirContrato(c);
      }
    } catch (_) {
      if (mounted) {
        mostrarMensaje(context, 'No se pudo abrir el PDF en este dispositivo.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final u = state.usuario!;
    final c = widget.contrato ?? state.miContrato;
    final rol = c?.rol ?? u.rolEfectivo;
    final perfil = state.perfil;
    final clausulas = clausulasContrato(
      rol: rol,
      nombre: c?.nombre ?? perfil.nombreCompleto,
      ci: c?.ci ?? perfil.ci,
      tienda: c?.tienda ?? state.miTienda?.nombre ?? '',
    );
    return PantallaCuenta(
      titulo: 'Contrato',
      resalte: 'Contrato',
      subtitulo: tituloContrato(rol),
      children: [
        if (c != null) _EstadoContrato(c) else _AvisoFirma(perfil: perfil),
        const SizedBox(height: Space.xl),
        for (final cl in clausulas) _ClausulaVista(cl),
        const SizedBox(height: Space.l),
        if (c != null) ...[
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.caps('Firma'), style: t.label()),
                FirmaVista(trazos: c.firma),
                Divider(color: p.textPrimary, height: 1),
                const SizedBox(height: 6),
                Text(c.nombre, style: t.body(14, 600)),
                Text(
                  'C.I. ${c.ci} · ${fechaCorta(c.fecha)}',
                  style: t.secondary(12.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.l),
          AppButton(
            label: 'Descargar PDF',
            icon: Icons.picture_as_pdf_outlined,
            onPressed: () => _exportar(c),
          ),
          const SizedBox(height: Space.m),
          AppButton(
            label: 'Imprimir',
            icon: Icons.print_outlined,
            secondary: true,
            onPressed: () => _exportar(c, imprimir: true),
          ),
        ] else if (state.requiereContrato) ...[
          SectionLabel(
            'Tu firma',
            trailing: ListenableBuilder(
              listenable: _firma,
              builder: (context, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Deshacer trazo',
                    onPressed: _firma.trazos.isEmpty ? null : _firma.deshacer,
                    icon: const Icon(Icons.undo_rounded, size: 20),
                  ),
                  IconButton(
                    tooltip: 'Borrar firma',
                    onPressed: _firma.trazos.isEmpty ? null : _firma.limpiar,
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ),
          FirmaPad(controller: _firma),
          const SizedBox(height: Space.l),
          CheckboxListTile(
            value: _acepto,
            onChanged: (v) => setState(() => _acepto = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: p.accent,
            title: Text(
              'Leí y acepto las siete cláusulas, incluida la de uso prohibido.',
              style: t.body(14),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: Space.s),
            Text(
              _error!,
              style: t.secondary(13).copyWith(color: p.accentStrong),
            ),
          ],
          const SizedBox(height: Space.l),
          ListenableBuilder(
            listenable: _firma,
            builder: (context, _) => AppButton(
              label: 'Firmar y aceptar',
              icon: Icons.draw_outlined,
              busy: _busy,
              onPressed: _acepto && !_firma.vacia && perfil.completoParaContrato
                  ? _firmar
                  : null,
            ),
          ),
          const SizedBox(height: Space.m),
          Text(notaFirmaElectronica, style: t.secondary(12)),
        ],
      ],
    );
  }
}

class _AvisoFirma extends StatelessWidget {
  const _AvisoFirma({required this.perfil});
  final PerfilPersonal perfil;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final completo = perfil.completoParaContrato;
    return SurfaceCard(
      borderColor: p.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.draw_outlined, color: p.accent),
              const SizedBox(width: Space.s),
              Expanded(child: Text('Firma pendiente', style: t.cardTitle(18))),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            completo
                ? 'Lee las cláusulas, firma abajo con el dedo y acepta. Después podrás descargar el PDF.'
                : 'Primero completa tu nombre, CI, celular y dirección: van impresos en el contrato.',
            style: t.secondary(13.5),
          ),
          if (!completo) ...[
            const SizedBox(height: Space.m),
            AppButton(
              label: 'Completar mis datos',
              icon: Icons.badge_outlined,
              secondary: true,
              onPressed: () => Navigator.push(
                context,
                appRoute(context, const DatosPersonalesScreen()),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EstadoContrato extends StatelessWidget {
  const _EstadoContrato(this.c);
  final Contrato c;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final color = c.vigente ? p.success : p.accentStrong;
    return SurfaceCard(
      borderColor: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                c.vigente ? Icons.verified_outlined : Icons.gpp_bad_outlined,
                color: color,
              ),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(
                  c.vigente ? 'Contrato vigente' : 'Contrato suspendido',
                  style: t.cardTitle(18),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.s),
          Text(
            'N.º ${c.numero} · firmado el ${fechaCorta(c.fecha)} · versión ${c.version}',
            style: t.secondary(13),
          ),
          if (!c.vigente)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'La administración revisa la cuenta por la cláusula quinta. Mientras tanto no se puede publicar stock ni precios.',
                style: t.secondary(13).copyWith(color: p.accentStrong),
              ),
            ),
          const SizedBox(height: Space.s),
          Text(
            'Huella ${c.huella.substring(0, 24)}…',
            style: t.mono(11),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _ClausulaVista extends StatelessWidget {
  const _ClausulaVista(this.c);
  final Clausula c;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final texto = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          c.titulo,
          style: t
              .body(15, 650)
              .copyWith(color: c.destacada ? p.accentStrong : p.textPrimary),
        ),
        const SizedBox(height: 4),
        Text(c.texto, style: t.body(14)),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.l),
      child: c.destacada
          ? Container(
              padding: const EdgeInsets.all(Space.l),
              decoration: BoxDecoration(
                color: p.accentStrong.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(Space.rRow),
                border: Border(
                  left: BorderSide(color: p.accentStrong, width: 3),
                ),
              ),
              child: texto,
            )
          : texto,
    );
  }
}

// ------------------------------------------------------ administración

/// Contratos firmados y alertas de sospecha (solo administración).
class ContratosAdminScreen extends StatefulWidget {
  const ContratosAdminScreen({super.key});
  @override
  State<ContratosAdminScreen> createState() => _ContratosAdminScreenState();
}

class _ContratosAdminScreenState extends State<ContratosAdminScreen> {
  late Future<(List<AlertaSospecha>, List<Usuario>)> _datos = _cargar();

  Future<(List<AlertaSospecha>, List<Usuario>)> _cargar() async {
    final s = AppScope.read(context);
    await s.cargarCuenta();
    return (
      await s.alertas(),
      s.esComunidad ? const <Usuario>[] : await s.usuariosLocales(),
    );
  }

  Contrato? _contratoDe(int? usuarioId) {
    if (usuarioId == null) return null;
    return AppScope.read(context).contratos
        .where((c) => c.usuarioId == usuarioId && c.cuenta.startsWith('l:'))
        .firstOrNull;
  }

  Future<void> _suspender(Contrato c, bool suspender) async {
    final state = AppScope.read(context);
    final motivo = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(
          suspender ? '¿Suspender el contrato?' : '¿Reactivar el contrato?',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              suspender
                  ? '${c.tienda.isEmpty ? c.nombre : c.tienda} no podrá publicar stock ni precios hasta que lo reactives. Se le avisará.'
                  : 'La tienda podrá volver a publicar.',
            ),
            if (suspender) ...[
              const SizedBox(height: 12),
              TextField(
                controller: motivo,
                decoration: const InputDecoration(
                  hintText: 'Motivo (se envía a la tienda)',
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(suspender ? 'Suspender' : 'Reactivar'),
          ),
        ],
      ),
    );
    final texto = motivo.text.trim();
    motivo.dispose();
    if (ok != true) return;
    await state.suspenderContrato(c, suspender, motivo: texto);
    if (mounted) {
      mostrarMensaje(
        context,
        suspender
            ? 'Contrato ${c.numero} suspendido'
            : 'Contrato ${c.numero} vigente',
      );
      setState(() => _datos = _cargar());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final contratos = state.contratos;
    return PantallaCuenta(
      titulo: 'Contratos y alertas',
      resalte: 'alertas',
      subtitulo: 'Cláusula quinta: revisa lo que publicó cada tienda y suspende si hay venta ilegal.',
      ancho: 860,
      children: [
        FutureBuilder(
          future: _datos,
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final (alertas, usuarios) = snap.data!;
            final firmados = {for (final c in contratos) c.usuarioId};
            final sinFirmar = usuarios
                .where(
                  (u) =>
                      (u.rol == Rol.negocio || u.rol == Rol.administrador) &&
                      !firmados.contains(u.id),
                )
                .toList();
            Widget numero(int n, String texto, Color c) => Expanded(
              child: SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$n', style: t.number(28).copyWith(color: c)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        t.caps(texto),
                        style: t.label(size: 10),
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    numero(
                      contratos.where((c) => c.vigente).length,
                      'Vigentes',
                      p.success,
                    ),
                    const SizedBox(width: Space.s),
                    numero(
                      contratos.where((c) => !c.vigente).length,
                      'Suspendidos',
                      p.accentStrong,
                    ),
                    const SizedBox(width: Space.s),
                    numero(sinFirmar.length, 'Sin firmar', p.warning),
                  ],
                ),
                const SizedBox(height: Space.xl),
                SectionLabel('Alertas de sospecha (${alertas.length})'),
                if (alertas.isEmpty)
                  Text('No hay cambios sospechosos.', style: t.secondary(14)),
                for (final a in alertas) ...[
                  _TarjetaAlerta(
                    alerta: a,
                    contrato: _contratoDe(
                      state.puntos
                          .where((x) => x.id == a.puntoId)
                          .firstOrNull
                          ?.propietarioId,
                    ),
                    onSuspender: (c) => _suspender(c, true),
                  ),
                  const SizedBox(height: Space.s),
                ],
                const SizedBox(height: Space.xl),
                SectionLabel('Contratos firmados (${contratos.length})'),
                for (final c in contratos) ...[
                  _FilaContrato(
                    c: c,
                    onVer: () => Navigator.push(
                      context,
                      appRoute(context, ContratoScreen(contrato: c)),
                    ),
                    onSuspender: () => _suspender(c, c.vigente),
                  ),
                  const SizedBox(height: Space.s),
                ],
                if (sinFirmar.isNotEmpty) ...[
                  const SizedBox(height: Space.xl),
                  const SectionLabel('Todavía sin firmar'),
                  for (final u in sinFirmar)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.pending_actions_outlined,
                        color: p.warning,
                      ),
                      title: Text(u.nombre, style: t.body(15, 600)),
                      subtitle: Text(
                        '${Rol.etiqueta(u.rol)} · ${u.email}',
                        style: t.secondary(12.5),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Historial de cambios de una tienda (sheet).
Future<void> verHistorialTienda(
  BuildContext context,
  int puntoId,
  String nombre,
) {
  final state = AppScope.read(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (c) {
      final t = c.type;
      final p = c.palette;
      return FractionallySizedBox(
        heightFactor: .7,
        child: FutureBuilder(
          future: state.historialTienda(puntoId),
          builder: (c, snap) => ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            children: [
              Text('Historial de $nombre', style: t.display(22)),
              const SizedBox(height: 4),
              Text(
                'Cada cambio de precio, stock, horario y respuesta queda registrado.',
                style: t.secondary(13),
              ),
              const SizedBox(height: Space.l),
              if (!snap.hasData)
                const Center(child: CircularProgressIndicator())
              else if (snap.data!.isEmpty)
                Text('Sin cambios registrados todavía.', style: t.secondary(14))
              else
                for (final e in snap.data!)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(iconoEvento(e.tipo), color: p.accent),
                    title: Text(e.detalle, style: t.body(14, 550)),
                    subtitle: Text(haceTiempo(e.fecha), style: t.secondary(12)),
                  ),
            ],
          ),
        ),
      );
    },
  );
}

IconData iconoEvento(String tipo) => switch (tipo) {
  TipoEvento.ingreso => Icons.login_rounded,
  TipoEvento.reporte => Icons.campaign_outlined,
  TipoEvento.zona => Icons.place_outlined,
  TipoEvento.resena => Icons.star_outline_rounded,
  TipoEvento.queja => Icons.report_outlined,
  TipoEvento.password => Icons.lock_reset_rounded,
  TipoEvento.perfil => Icons.badge_outlined,
  TipoEvento.contrato => Icons.draw_outlined,
  TipoEvento.precio => Icons.sell_outlined,
  TipoEvento.stock => Icons.inventory_2_outlined,
  TipoEvento.horario => Icons.schedule_rounded,
  TipoEvento.respuesta => Icons.reply_rounded,
  TipoEvento.suspension => Icons.gpp_bad_outlined,
  _ => Icons.history_rounded,
};

String haceTiempo(DateTime f, {DateTime? ahora}) {
  final d = (ahora ?? DateTime.now()).difference(f);
  if (d.inMinutes < 1) return 'ahora';
  if (d.inMinutes < 60) return 'hace ${d.inMinutes} min';
  if (d.inHours < 24) return 'hace ${d.inHours} h';
  if (d.inDays == 1) return 'ayer';
  if (d.inDays < 30) return 'hace ${d.inDays} días';
  return fechaCorta(f);
}

class _TarjetaAlerta extends StatelessWidget {
  const _TarjetaAlerta({
    required this.alerta,
    required this.contrato,
    required this.onSuspender,
  });
  final AlertaSospecha alerta;
  final Contrato? contrato;
  final ValueChanged<Contrato> onSuspender;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return SurfaceCard(
      borderColor: p.accentStrong,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: p.accentStrong,
                size: 20,
              ),
              const SizedBox(width: Space.s),
              Expanded(child: Text(alerta.nombre, style: t.cardTitle(16))),
              Text(
                t.caps(alerta.motivo),
                style: t.label(color: p.accentStrong),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(alerta.detalle, style: t.body(14)),
          Text(haceTiempo(alerta.fecha), style: t.secondary(12)),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            children: [
              TextButton.icon(
                onPressed: () =>
                    verHistorialTienda(context, alerta.puntoId, alerta.nombre),
                icon: const Icon(Icons.history_rounded, size: 18),
                label: const Text('Ver historial'),
              ),
              if (contrato?.vigente == true)
                TextButton.icon(
                  onPressed: () => onSuspender(contrato!),
                  style: TextButton.styleFrom(foregroundColor: p.accentStrong),
                  icon: const Icon(Icons.block_rounded, size: 18),
                  label: const Text('Suspender'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilaContrato extends StatelessWidget {
  const _FilaContrato({
    required this.c,
    required this.onVer,
    required this.onSuspender,
  });
  final Contrato c;
  final VoidCallback onVer, onSuspender;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return SurfaceCard(
      onTap: onVer,
      child: Row(
        children: [
          Icon(
            c.vigente ? Icons.verified_outlined : Icons.gpp_bad_outlined,
            color: c.vigente ? p.success : p.accentStrong,
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.tienda.isEmpty ? c.nombre : c.tienda,
                  style: t.body(15, 600),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${c.numero} · ${Rol.etiqueta(c.rol)} · ${fechaCorta(c.fecha)}',
                  style: t.secondary(12.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Descargar PDF',
            onPressed: () => compartirContrato(c),
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
          if (c.rol == Rol.negocio)
            IconButton(
              tooltip: c.vigente ? 'Suspender' : 'Reactivar',
              onPressed: onSuspender,
              icon: Icon(
                c.vigente ? Icons.block_rounded : Icons.restart_alt_rounded,
                color: c.vigente ? p.accentStrong : p.success,
              ),
            ),
        ],
      ),
    );
  }
}
