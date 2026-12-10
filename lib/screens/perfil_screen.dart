import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/demo_data.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/pill_chip.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/status_pill.dart';
import '../widgets/effects/staggered_entrance.dart';
import '../models/cuenta.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';
import '../services/contrato_pdf.dart';
import '../services/descarga.dart';
import '../state/app_state.dart';
import '../widgets/cuenta/firma_pad.dart';
import 'cuenta_screens.dart';
import 'admin_screen.dart';
import 'home_shell.dart';
import 'tutorial_screen.dart';
import 'login_screen.dart';

const equipo = [
  (
    'Alaitz Keyra Felipez Ledezma',
    'Líder de proyecto / Scrum Master',
    'Modelo de datos, SQLite local, cuentas y zonas favoritas sin conexión',
  ),
  (
    'Jhoel Sebastian Mollo Ramirez',
    'Repositorio y configuración',
    'Ramas y PR, filtros por zona, insumo y estado, reportar estado',
  ),
  (
    'Hugo Santiago Nava Gonzales',
    'Diseño de interfaz (UI)',
    'Bocetos, estilos, inicio, lista y detalle; backend Comunidad y Firestore',
  ),
];

/// Mi cuenta: quién soy, mis datos, mi actividad, mi contrato y ajustes.
/// En el celular es una sola columna; en la web (900 px o más), tres.
class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final u = state.usuario!;
    final ancho = MediaQuery.sizeOf(context).width >= 900;

    final quien = <Widget>[
      u.esInvitado
          ? const _TarjetaInvitado()
          : _TarjetaUsuario(usuario: u, onZona: () => _elegirZona(context)),
      if (u.esAdmin) ...[
        const SizedBox(height: Space.m),
        AppButton(
          label: 'Panel de administración',
          icon: Icons.admin_panel_settings_outlined,
          onPressed: () =>
              Navigator.push(context, appRoute(context, const AdminScreen())),
        ),
      ],
      if (!u.esInvitado) ...[
        const SizedBox(height: Space.m),
        _Numeros(onReportes: () => _historial(context)),
        const SizedBox(height: Space.xl),
        const _DatosPersonales(),
      ],
      const SizedBox(height: Space.xl),
      _Permisos(rol: u.rolEfectivo),
    ];

    final actividad = <Widget>[
      if (state.requiereContrato) ...[
        const _TarjetaContrato(),
        const SizedBox(height: Space.xl),
      ],
      if (u.esNegocio) ...[
        const _TiendaLegal(),
        const SizedBox(height: Space.xl),
      ],
      if (!u.esInvitado && !u.esNegocio && !u.esAdmin) ...[
        const _Nivel(),
        const SizedBox(height: Space.xl),
        const _Impacto(),
        const SizedBox(height: Space.xl),
        _UltimosReportes(onTodos: () => _historial(context)),
        const SizedBox(height: Space.xl),
      ],
      if (!u.esInvitado) ...[
        const _ActividadReciente(),
        const SizedBox(height: Space.xl),
        const _ZonasGuardadas(),
      ],
    ];

    final ajustes = <Widget>[
      if (!u.esInvitado) ...[
        const SectionLabel('Seguridad'),
        _Grupo(
          children: [
            _Opcion(
              icono: Icons.lock_reset_rounded,
              titulo: 'Cambiar contraseña',
              valor: state.perfil.passwordCambiada == null
                  ? 'Nunca'
                  : haceTiempo(state.perfil.passwordCambiada!),
              onTap: () => Navigator.push(
                context,
                appRoute(context, const CambiarPasswordScreen()),
              ),
            ),
            _Opcion(
              icono: Icons.devices_outlined,
              titulo: 'Sesiones recientes',
              valor: AppState.dispositivoActual,
              onTap: () => _sesiones(context),
            ),
            _Opcion(
              icono: Icons.logout_rounded,
              titulo: 'Cerrar sesión en todos',
              onTap: () => _cerrarEnTodos(context),
            ),
          ],
        ),
        const SizedBox(height: Space.xl),
        const _Avisos(),
        const SizedBox(height: Space.xl),
      ],
      const SectionLabel('Apariencia'),
      const _Temas(),
      const SizedBox(height: Space.xl),
      const SectionLabel('Preferencias'),
      _Grupo(
        children: [
          _Opcion(
            icono: Icons.place_outlined,
            titulo: 'Zona principal',
            valor: u.zona,
            onTap: () => _elegirZona(context),
          ),
          _Opcion(
            icono: state.sonido
                ? Icons.volume_up_outlined
                : Icons.volume_off_outlined,
            titulo: 'Sonido de avisos',
            trailing: Switch(
              value: state.sonido,
              onChanged: state.cambiarSonido,
            ),
            onTap: () => state.cambiarSonido(!state.sonido),
          ),
        ],
      ),
      const SizedBox(height: Space.xl),
      const SectionLabel('Emergencias y denuncias'),
      _Grupo(
        children: [
          if (!u.esInvitado)
            _Opcion(
              icono: Icons.emergency_outlined,
              titulo: 'Contacto de emergencia',
              valor: state.perfil.emergencia.isEmpty
                  ? 'Agregar'
                  : state.perfil.emergencia,
              onTap: () => Navigator.push(
                context,
                appRoute(context, const DatosPersonalesScreen()),
              ),
            ),
          _Opcion(
            icono: Icons.local_gas_station_outlined,
            titulo: 'Denunciar a la ANH',
            valor: 'Reventa o precio ilegal',
            onTap: () => _abrir(context, 'https://www.anh.gob.bo'),
          ),
        ],
      ),
      if (!u.esInvitado) ...[
        const SizedBox(height: Space.xl),
        const SectionLabel('Privacidad y datos'),
        _Grupo(
          children: [
            _Opcion(
              icono: Icons.download_rounded,
              titulo: 'Descargar mis datos',
              valor: 'JSON',
              onTap: () => _descargarDatos(context),
            ),
            if (!u.esComunidad && !u.esAdmin)
              _Opcion(
                icono: Icons.person_remove_outlined,
                titulo: 'Eliminar mi cuenta',
                peligro: true,
                onTap: () => _eliminar(context),
              ),
          ],
        ),
      ],
      const SizedBox(height: Space.xl),
      const SectionLabel('Ayuda'),
      _Grupo(
        children: [
          _Opcion(
            icono: Icons.school_outlined,
            titulo: 'Ver tutorial',
            onTap: () => Navigator.push(
              context,
              fadeRoute(context, const TutorialScreen()),
            ),
          ),
          _Opcion(
            icono: state.enLinea ? Icons.wifi_rounded : Icons.wifi_off_rounded,
            titulo: 'Datos sin conexión',
            valor: state.esComunidad
                ? (state.enLinea ? 'En línea' : 'Sin señal')
                : (state.repo.persistente ? 'Guardados' : 'En memoria'),
          ),
          _Opcion(
            icono: Icons.info_outline_rounded,
            titulo: 'Acerca de AbastoZona',
            valor: 'equipo · v2.0',
            onTap: () => _equipo(context),
          ),
        ],
      ),
      if (!u.esInvitado) ...[
        const SizedBox(height: Space.xl),
        AppButton(
          label: 'Cerrar sesión',
          icon: Icons.logout_rounded,
          secondary: true,
          onPressed: () => _cerrarSesion(context),
        ),
      ],
      const SizedBox(height: Space.l),
      Text(
        'AbastoZona 2.0 · Programación Móvil · Universidad Privada del Valle. Los puntos de ejemplo son ficticios.',
        textAlign: TextAlign.center,
        style: context.type.secondary(12),
      ),
    ];

    Widget columna(List<Widget> hijos, int desde) {
      var i = desde;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final w in hijos)
            w is SizedBox ? w : Reveal(index: i++, child: w),
        ],
      );
    }

    return TabScroll(
      ancho: ancho ? 1240 : 980,
      onRefresh: u.esInvitado ? null : state.cargarCuenta,
      children: [
        const Reveal(
          index: 0,
          child: ScreenHeader(step: 5, title: 'Mi cuenta', highlight: 'cuenta'),
        ),
        const SizedBox(height: Space.xl),
        if (ancho)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: columna(quien, 1)),
              const SizedBox(width: Space.xl),
              Expanded(child: columna(actividad, 4)),
              const SizedBox(width: Space.xl),
              Expanded(child: columna(ajustes, 7)),
            ],
          )
        else
          columna([
            ...quien,
            if (actividad.isNotEmpty) const SizedBox(height: Space.xl),
            ...actividad,
            const SizedBox(height: Space.xl),
            ...ajustes,
          ], 1),
      ],
    );
  }

  Future<void> _abrir(BuildContext context, String url) async {
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    ).catchError((_) => false);
    if (!ok && context.mounted) {
      mostrarMensaje(context, 'No se pudo abrir $url');
    }
  }

  void _sesiones(BuildContext context) {
    final state = AppScope.read(context);
    final ingresos = state.actividad
        .where((e) => e.tipo == TipoEvento.ingreso)
        .take(8)
        .toList();
    showModalBottomSheet<void>(
      context: context,
      builder: (c) {
        final t = c.type;
        final p = c.palette;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            children: [
              Text('Sesiones recientes', style: t.display(22)),
              const SizedBox(height: 4),
              Text(
                state.esComunidad
                    ? 'Tu cuenta en línea puede estar abierta en varios dispositivos.'
                    : 'Tu cuenta local solo existe en este dispositivo.',
                style: t.secondary(13),
              ),
              const SizedBox(height: Space.m),
              for (final (k, e) in ingresos.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    e.detalle.contains('web')
                        ? Icons.language_rounded
                        : Icons.phone_android_rounded,
                    color: k == 0 ? p.accent : p.textSecondary,
                  ),
                  title: Text(e.detalle, style: t.body(15, 600)),
                  subtitle: Text(
                    k == 0
                        ? 'Esta sesión · ${haceTiempo(e.fecha)}'
                        : haceTiempo(e.fecha),
                    style: t.secondary(12.5),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _cerrarEnTodos(BuildContext context) async {
    final state = AppScope.read(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Cerrar sesión en todos?'),
        content: Text(
          state.esComunidad
              ? 'Se cerrará tu cuenta en el celular, la web y cualquier otro dispositivo. Tendrás que volver a entrar.'
              : 'Tu cuenta local solo está en este dispositivo: se cerrará aquí.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Cerrar en todos'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final nav = Navigator.of(context, rootNavigator: true);
    final ruta = appRoute<void>(context, const LoginScreen());
    try {
      await state.cerrarEnTodos();
      nav.pushAndRemoveUntil(ruta, (_) => false);
    } on AuthException catch (e) {
      if (context.mounted) mostrarMensaje(context, e.message);
    }
  }

  Future<void> _descargarDatos(BuildContext context) async {
    final state = AppScope.read(context);
    final json = state.exportarMisDatos();
    final nombre = 'mis_datos_abastozona_${state.usuario!.id}.json';
    if (descargarTexto(nombre, json, 'application/json')) {
      mostrarMensaje(context, 'Descargado: $nombre');
      return;
    }
    await Clipboard.setData(ClipboardData(text: json));
    if (context.mounted) {
      mostrarMensaje(
        context,
        'Tus datos se copiaron al portapapeles (${json.length} caracteres).',
      );
    }
  }

  Future<void> _eliminar(BuildContext context) async {
    final state = AppScope.read(context);
    final clave = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Eliminar tu cuenta?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              state.miContrato != null
                  ? 'Se borran tus datos personales y tu actividad de este dispositivo. Tu contrato firmado se conserva como respaldo legal (cláusula sexta). No se puede deshacer.'
                  : 'Se borran tu cuenta, tus datos personales y tu actividad de este dispositivo. No se puede deshacer.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: clave,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: 'Escribe tu contraseña para confirmar',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.palette.accentStrong,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    final password = clave.text;
    clave.dispose();
    if (ok != true || !context.mounted) return;
    final nav = Navigator.of(context, rootNavigator: true);
    final ruta = appRoute<void>(context, const LoginScreen());
    try {
      await state.eliminarCuenta(password);
      nav.pushAndRemoveUntil(ruta, (_) => false);
    } on AuthException catch (e) {
      if (context.mounted) mostrarMensaje(context, e.message);
    } on StateError catch (e) {
      if (context.mounted) mostrarMensaje(context, e.message);
    }
  }

  Future<void> _cerrarSesion(BuildContext context) async {
    final t = context.type;
    final pendientes = AppScope.read(context).pendientes;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('¿Cerrar sesión?', style: t.display(22)),
        content: Text(
          pendientes > 0
              ? 'Tienes $pendientes reporte(s) sin enviar. Se enviarán cuando vuelvas a entrar con esta cuenta.'
              : 'Podrás volver a entrar con tu correo y contraseña.',
          style: t.body(15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) await irALogin(context);
  }

  void _elegirZona(BuildContext context) {
    final state = AppScope.read(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (c) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Zona principal', style: c.type.display(24)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              children: [
                for (final z in zonas.skip(1))
                  PillChip(
                    label: z,
                    selected: state.usuario?.zona == z,
                    onTap: () async {
                      await state.cambiarZona(z);
                      if (c.mounted) Navigator.pop(c);
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _equipo(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) {
        final t = c.type;
        final p = c.palette;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            children: [
              Text('Equipo AbastoZona', style: t.display(24)),
              const SizedBox(height: 16),
              for (final (k, m) in equipo.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '0${k + 1}',
                        style: t.mono(13, 700).copyWith(color: p.accent),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.$1, style: t.body(15, 650)),
                            Text(t.caps(m.$2), style: t.label(color: p.accent)),
                            const SizedBox(height: 4),
                            Text(m.$3, style: t.secondary(13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _historial(BuildContext context) {
    final state = AppScope.read(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) {
        final t = c.type;
        final p = c.palette;
        return FractionallySizedBox(
          heightFactor: .7,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            children: [
              Text('Mis reportes', style: t.display(24)),
              const SizedBox(height: 16),
              if (state.reportes.isEmpty)
                Text(
                  'Todavía no reportaste ningún punto.',
                  style: t.secondary(14),
                ),
              for (final rep in state.reportes)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    iconoEstado(rep.estado),
                    color: p.estado(rep.estado),
                  ),
                  title: Text(rep.nombre, style: t.body(15, 600)),
                  subtitle: Text(
                    '${rep.zona} · ${etiquetaEstado(rep.estado)} · ${_fecha(rep.fecha)}',
                    style: t.secondary(12.5),
                  ),
                  onTap: () {
                    final punto = state.puntos
                        .where((x) => x.id == rep.puntoId)
                        .firstOrNull;
                    Navigator.pop(c);
                    if (punto == null) {
                      mostrarMensaje(
                        context,
                        'Este punto fue retirado. Su reporte se conserva.',
                      );
                    } else {
                      HomeShell.of(context)?.abrirDetalle(punto);
                    }
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  static String _fecha(DateTime f) =>
      '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')} '
      '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';
}

/// Cierra la sesión actual y vuelve a la pantalla de ingreso.
Future<void> irALogin(BuildContext context) async {
  final state = AppScope.read(context);
  final nav = Navigator.of(context, rootNavigator: true);
  final ruta = appRoute<void>(context, const LoginScreen());
  await state.cerrarSesion();
  nav.pushAndRemoveUntil(ruta, (_) => false);
}

/// Tarjeta con foto (iniciales), nombre, correo, rol, zona y tipo de cuenta.
class _TarjetaUsuario extends StatelessWidget {
  const _TarjetaUsuario({required this.usuario, required this.onZona});
  final Usuario usuario;
  final VoidCallback onZona;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final u = usuario;
    final state = AppScope.of(context);
    final completo = state.perfil.completitud;
    final subtitulo = u.esAdmin
        ? 'Administración'
        : u.esNegocio
        ? (state.miTienda?.nombre ?? 'Negocio sin tienda')
        : '${state.nivel.nombre} · nivel ${state.nivel.numero}';
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: Space.xl),
            alignment: Alignment.centerRight,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [p.accent, p.accentStrong]),
            ),
            child: Text(
              t.caps(u.zona),
              style: t
                  .hero(26)
                  .copyWith(color: p.onAccent.withValues(alpha: .35)),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.xl,
              Space.l,
              Space.xl,
              Space.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.caps(subtitulo), style: t.label(color: p.accent)),
                const SizedBox(height: Space.s),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: p.accent, width: 2),
                      ),
                      child: CircleAvatar(
                        radius: 32,
                        backgroundColor: p.accent,
                        child: Text(
                          u.iniciales,
                          style: t.hero(24).copyWith(color: p.onAccent),
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.l),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            u.nombre,
                            style: t.cardTitle(22),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            u.email,
                            style: t.secondary(13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.l),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Etiqueta(
                      icono: Icons.verified_user_outlined,
                      texto: 'Rol · ${Rol.etiqueta(u.rolEfectivo)}',
                      fuerte: true,
                    ),
                    _Etiqueta(
                      icono: Icons.place_outlined,
                      texto: u.zona,
                      onTap: onZona,
                    ),
                    _Etiqueta(
                      icono: u.esComunidad
                          ? Icons.cloud_outlined
                          : Icons.phone_android_rounded,
                      texto: u.esComunidad ? 'En línea' : 'Este celular',
                    ),
                  ],
                ),
                if (completo < 1) ...[
                  const SizedBox(height: Space.l),
                  InkWell(
                    borderRadius: BorderRadius.circular(Space.rRow),
                    onTap: () => Navigator.push(
                      context,
                      appRoute(context, const DatosPersonalesScreen()),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Perfil al ${(completo * 100).round()} % · completa tus datos',
                            style: t.secondary(12.5),
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: completo,
                              minHeight: 6,
                              backgroundColor: p.surfaceMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lo que ve el invitado: le explica qué gana con una cuenta y le da los
/// botones arriba, no escondidos al final.
class _TarjetaInvitado extends StatelessWidget {
  const _TarjetaInvitado();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return SurfaceCard(
      padding: const EdgeInsets.all(Space.xl),
      borderColor: p.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: p.surfaceElevated,
                child: Icon(
                  Icons.person_outline_rounded,
                  size: 30,
                  color: p.accent,
                ),
              ),
              const SizedBox(width: Space.l),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Estás como invitado', style: t.cardTitle(20)),
                    const SizedBox(height: 2),
                    Text(
                      'Crea una cuenta gratis para reportar, opinar y guardar tus zonas.',
                      style: t.secondary(13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.l),
          AppButton(
            label: 'Crear cuenta o iniciar sesión',
            icon: Icons.login_rounded,
            onPressed: () => irALogin(context),
          ),
        ],
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta({
    required this.icono,
    required this.texto,
    this.fuerte = false,
    this.onTap,
  });
  final IconData icono;
  final String texto;
  final bool fuerte;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final color = fuerte ? p.onAccent : p.textPrimary;
    return Material(
      color: fuerte ? p.accent : p.surfaceElevated,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, size: 15, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  t.caps(texto),
                  style: t.label(color: color),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 2),
                Icon(Icons.expand_more_rounded, size: 15, color: color),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Cuadrito con un número grande (reportes, en cola, zonas).
class _Dato extends StatelessWidget {
  const _Dato({
    required this.numero,
    required this.texto,
    required this.icono,
    this.onTap,
  });
  final int numero;
  final String texto;
  final IconData icono;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return SurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        vertical: Space.l,
        horizontal: Space.m,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 18, color: p.accent),
          const SizedBox(height: 6),
          Text('$numero', style: t.number(28)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(t.caps(texto), style: t.label(size: 11), maxLines: 1),
          ),
        ],
      ),
    );
  }
}

/// Agrupa varias opciones en una sola tarjeta con líneas finas entre ellas.
class _Grupo extends StatelessWidget {
  const _Grupo({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var k = 0; k < children.length; k++) ...[
            if (k > 0) Divider(height: 1, indent: 56, color: p.border),
            children[k],
          ],
        ],
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.icono,
    required this.titulo,
    this.valor = '',
    this.trailing,
    this.onTap,
    this.peligro = false,
  });
  final IconData icono;
  final String titulo, valor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool peligro;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.l),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: (peligro ? p.accentStrong : p.accent).withValues(
                    alpha: .12,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icono,
                  size: 17,
                  color: peligro ? p.accentStrong : p.accent,
                ),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Text(
                  titulo,
                  style: t
                      .body(15, 550)
                      .copyWith(color: peligro ? p.accentStrong : null),
                ),
              ),
              if (valor.isNotEmpty)
                Flexible(
                  child: Text(
                    valor,
                    style: t.secondary(13),
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              if (trailing == null && onTap != null) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: p.textSecondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Lo que puede hacer cada rol, para que la diferencia se vea en la app.
class _Permisos extends StatelessWidget {
  const _Permisos({required this.rol});
  final String rol;
  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    final lista = switch (rol) {
      Rol.administrador => const [
        'Ve estadísticas y gráficos de toda Cochabamba',
        'Verifica tiendas y gestiona el catálogo completo',
        'Modera reseñas y responde quejas',
        'Asigna roles y exporta los datos en CSV',
      ],
      Rol.negocio => const [
        'Administra su tienda: estado, stock por sección y horario',
        'Responde reseñas y quejas de sus clientes',
        'Recibe un aviso con cada opinión nueva',
        'No califica a otras tiendas',
      ],
      Rol.invitado => const [
        'Consulta puntos, el mapa y los estados',
        'Con cuenta: reporta, opina y guarda zonas',
      ],
      _ => const [
        'Busca insumos por zona, tipo y estado',
        'Reporta el estado real de cada punto',
        'Deja reseñas y quejas formales',
        'Guarda zonas y recibe avisos cuando cambian',
      ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Lo que puede hacer tu cuenta'),
        for (final x in lista)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 18,
                  color: p.success,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(x, style: t.body(14))),
              ],
            ),
          ),
      ],
    );
  }
}

/// Cuatro números de la cuenta: reportes, en cola, zonas y opiniones.
class _Numeros extends StatelessWidget {
  const _Numeros({required this.onReportes});
  final VoidCallback onReportes;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final datos = [
      (state.reportes.length, 'Reportes', Icons.campaign_outlined, onReportes),
      (state.pendientes, 'En cola', Icons.cloud_upload_outlined, null),
      (
        state.favoritas.length,
        'Zonas',
        Icons.favorite_border_rounded,
        () => HomeShell.of(context)?.irA('Mis zonas'),
      ),
      (state.misAportes, 'Opiniones', Icons.star_outline_rounded, null),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final porFila = c.maxWidth < 340 ? 2 : 4;
        final w = (c.maxWidth - Space.s * (porFila - 1)) / porFila;
        return Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            for (final d in datos)
              SizedBox(
                width: w,
                child: _Dato(
                  numero: d.$1,
                  texto: d.$2,
                  icono: d.$3,
                  onTap: d.$4,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Datos personales con el celular destacado y botón para editarlos.
class _DatosPersonales extends StatelessWidget {
  const _DatosPersonales();
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final d = state.perfil;
    final u = state.usuario!;
    Widget fila(IconData i, String k, String v, {bool fuerte = false}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(i, size: 18, color: fuerte ? p.accent : p.textSecondary),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.caps(k), style: t.label(size: 10)),
                    const SizedBox(height: 2),
                    Text(
                      v.isEmpty ? 'Sin completar' : v,
                      style: v.isEmpty
                          ? t.secondary(14).copyWith(color: p.textDisabled)
                          : t.body(fuerte ? 16 : 14.5, fuerte ? 650 : 450),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    String tel(String n) => n.length == 8
        ? '+591 ${n.substring(0, 3)} ${n.substring(3, 5)} ${n.substring(5)}'
        : n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          'Datos personales',
          trailing: TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              appRoute(context, const DatosPersonalesScreen()),
            ),
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Editar'),
          ),
        ),
        SurfaceCard(
          padding: const EdgeInsets.fromLTRB(
            Space.l,
            Space.s,
            Space.l,
            Space.s,
          ),
          child: Column(
            children: [
              fila(
                Icons.phone_iphone_rounded,
                'Celular / WhatsApp',
                tel(d.telefono),
                fuerte: true,
              ),
              fila(
                Icons.badge_outlined,
                'Nombre completo',
                d.nombreCompleto.isEmpty ? u.nombre : d.nombreCompleto,
              ),
              fila(Icons.credit_card_rounded, 'Carnet de identidad', d.ci),
              fila(Icons.alternate_email_rounded, 'Correo', u.email),
              fila(Icons.home_outlined, 'Dirección', d.direccion),
            ],
          ),
        ),
      ],
    );
  }
}

/// Estado del contrato (negocio y administración) con acceso al PDF.
class _TarjetaContrato extends StatelessWidget {
  const _TarjetaContrato();
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final c = state.miContrato;
    final color = c == null
        ? p.warning
        : c.vigente
        ? p.success
        : p.accentStrong;
    void abrir() =>
        Navigator.push(context, appRoute(context, const ContratoScreen()));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Contrato de afiliación'),
        SurfaceCard(
          borderColor: color,
          onTap: abrir,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    c == null
                        ? Icons.draw_outlined
                        : c.vigente
                        ? Icons.verified_outlined
                        : Icons.gpp_bad_outlined,
                    color: color,
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: Text(
                      c == null
                          ? 'Firma pendiente'
                          : c.vigente
                          ? 'Firmado y vigente'
                          : 'Suspendido',
                      style: t.cardTitle(18),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textSecondary),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                c == null
                    ? (state.esNegocio
                          ? 'Firma el contrato para publicar stock y precios. Incluye la cláusula de uso prohibido (ventas ilegales).'
                          : 'Como administración, también aceptas el contrato antes de moderar.')
                    : 'N.º ${c.numero} · ${fechaCorta(c.fecha)} · Ley 453, Ley 164 y Código Penal.',
                style: t.secondary(13),
              ),
              if (c != null) ...[
                const SizedBox(height: Space.s),
                FirmaVista(trazos: c.firma, alto: 48),
                const SizedBox(height: Space.s),
                Wrap(
                  spacing: Space.s,
                  children: [
                    TextButton.icon(
                      onPressed: () async {
                        try {
                          await compartirContrato(c);
                        } catch (_) {
                          if (context.mounted) {
                            mostrarMensaje(context, 'No se pudo abrir el PDF.');
                          }
                        }
                      },
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      label: const Text('Descargar PDF'),
                    ),
                    TextButton.icon(
                      onPressed: abrir,
                      icon: const Icon(Icons.article_outlined, size: 18),
                      label: const Text('Leer cláusulas'),
                    ),
                  ],
                ),
              ] else ...[
                const SizedBox(height: Space.m),
                AppButton(
                  label: 'Leer y firmar',
                  icon: Icons.draw_outlined,
                  onPressed: abrir,
                ),
              ],
            ],
          ),
        ),
        if (state.esAdmin) ...[
          const SizedBox(height: Space.m),
          AppButton(
            label: 'Contratos y alertas',
            icon: Icons.policy_outlined,
            secondary: true,
            onPressed: () => Navigator.push(
              context,
              appRoute(context, const ContratosAdminScreen()),
            ),
          ),
        ],
      ],
    );
  }
}

/// Datos legales y reputación de la tienda (cuenta de negocio).
class _TiendaLegal extends StatelessWidget {
  const _TiendaLegal();
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final tienda = state.miTienda;
    final id = tienda?.id;
    final d = state.perfil.tienda;
    final promedio = id == null ? null : state.promedioDe(id);
    final abiertas = id == null
        ? 0
        : state.quejasDe(id).where((q) => q.respuesta.isEmpty).length;
    final resenas = id == null ? 0 : state.resenasDe(id).length;
    Widget dato(String k, String v) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(width: 92, child: Text(t.caps(k), style: t.label(size: 10))),
          Expanded(
            child: Text(
              v.isEmpty ? 'Sin completar' : v,
              style: v.isEmpty
                  ? t.secondary(13.5).copyWith(color: p.textDisabled)
                  : t.body(14, 500),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
    Widget metrica(String n, String texto) => Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: Space.s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(n, style: t.number(24)),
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
        SectionLabel(
          'Mi tienda',
          trailing: tienda?.verificado == true
              ? Text(t.caps('✓ verificada'), style: t.label(color: p.success))
              : null,
        ),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tienda?.nombre ?? 'Todavía sin tienda',
                style: t.cardTitle(18),
              ),
              const SizedBox(height: Space.m),
              dato('Razón social', d.razonSocial),
              dato('NIT', d.nit),
              dato('Licencia', d.licencia),
              const SizedBox(height: Space.s),
              Divider(color: p.border),
              const SizedBox(height: Space.s),
              Row(
                children: [
                  metrica(
                    promedio == null ? '—' : promedio.toStringAsFixed(1),
                    'Estrellas',
                  ),
                  metrica('$abiertas', 'Quejas abiertas'),
                  metrica('$resenas', 'Reseñas'),
                ],
              ),
              if (id != null) ...[
                const SizedBox(height: Space.s),
                TextButton.icon(
                  onPressed: () =>
                      verHistorialTienda(context, id, tienda!.nombre),
                  icon: const Icon(Icons.history_rounded, size: 18),
                  label: const Text('Historial de cambios'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Nivel de vecino y cuánto falta para el siguiente.
class _Nivel extends StatelessWidget {
  const _Nivel();
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final n = state.nivel;
    final puntos = state.puntosVecino;
    final sig = n.siguiente;
    return SurfaceCard(
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.accent.withValues(alpha: .14),
              shape: BoxShape.circle,
            ),
            child: Text(
              '${n.numero}',
              style: t.number(24).copyWith(color: p.accent),
            ),
          ),
          const SizedBox(width: Space.l),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n.nombre, style: t.cardTitle(17)),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: n.progreso(puntos),
                    minHeight: 6,
                    backgroundColor: p.surfaceMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sig == null
                      ? '$puntos aportes · nivel máximo'
                      : 'Faltan ${n.hasta! - puntos} aportes para «${sig.nombre}»',
                  style: t.secondary(12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Mis reportes por estado, en barras de colores.
class _Impacto extends StatelessWidget {
  const _Impacto();
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final r = state.reportes;
    final total = r.isEmpty ? 1 : r.length;
    final zonasR = {for (final x in r) x.zona}.length;
    Widget barra(String estado) {
      final n = r.where((x) => x.estado == estado).length;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            SizedBox(
              width: 104,
              child: Text(
                etiquetaEstado(estado),
                style: t.secondary(13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: n / total,
                  minHeight: 10,
                  color: p.estado(estado),
                  backgroundColor: p.surfaceMuted,
                ),
              ),
            ),
            SizedBox(
              width: 32,
              child: Text(
                '$n',
                textAlign: TextAlign.end,
                style: t.mono(13, 700),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Tu impacto'),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                r.isEmpty
                    ? 'Cuando reportes un punto, tus vecinos lo verán antes de salir de casa.'
                    : 'Tus ${r.length} reportes ayudaron a vecinos de $zonasR zona(s).',
                style: t.body(14),
              ),
              const SizedBox(height: Space.m),
              for (final e in estados) barra(e),
            ],
          ),
        ),
      ],
    );
  }
}

class _UltimosReportes extends StatelessWidget {
  const _UltimosReportes({required this.onTodos});
  final VoidCallback onTodos;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.type;
    final ultimos = state.reportes.take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          'Tus últimos reportes',
          trailing: state.reportes.length > 3
              ? TextButton(onPressed: onTodos, child: const Text('Ver todos'))
              : null,
        ),
        if (ultimos.isEmpty)
          Text('Todavía no reportaste ningún punto.', style: t.secondary(14))
        else
          _Grupo(
            children: [
              for (final r in ultimos)
                _Opcion(
                  icono: iconoEstado(r.estado),
                  titulo: r.nombre,
                  valor: haceTiempo(r.fecha),
                  onTap: onTodos,
                ),
            ],
          ),
      ],
    );
  }
}

/// Bitácora de la cuenta (ingresos, cambios de datos, contrato...).
class _ActividadReciente extends StatelessWidget {
  const _ActividadReciente();
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final eventos = state.actividad.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Actividad reciente'),
        if (eventos.isEmpty)
          Text('Aquí verás tus movimientos.', style: t.secondary(14))
        else
          SurfaceCard(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.l,
              vertical: Space.s,
            ),
            child: Column(
              children: [
                for (final e in eventos)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Icon(iconoEvento(e.tipo), size: 18, color: p.accent),
                        const SizedBox(width: Space.m),
                        Expanded(
                          child: Text(
                            e.tipo == TipoEvento.ingreso
                                ? 'Entró desde ${e.detalle}'
                                : e.detalle,
                            style: t.body(14),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: Space.s),
                        Text(haceTiempo(e.fecha), style: t.secondary(12)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ZonasGuardadas extends StatelessWidget {
  const _ZonasGuardadas();
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.type;
    final zonasG = state.favoritas.toList()..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          'Zonas guardadas',
          trailing: Text(
            t.caps('sin señal ✓'),
            style: t.label(color: context.palette.success),
          ),
        ),
        if (zonasG.isEmpty)
          Text(
            'Guarda una zona desde «Puntos» para recibir avisos.',
            style: t.secondary(14),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final z in zonasG)
                PillChip(
                  selected: false,
                  label:
                      '$z · ${state.puntos.where((x) => x.zona == z).length}',
                  onTap: () => HomeShell.of(context)?.irA('Mis zonas'),
                ),
            ],
          ),
      ],
    );
  }
}

/// Qué avisos recibir y en qué horario.
class _Avisos extends StatelessWidget {
  const _Avisos();
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final a = state.perfil.avisos;
    Future<void> cambiar(PreferenciasAvisos n) =>
        state.guardarPerfil(state.perfil.copyWith(avisos: n));
    String h(int x) => '${x.toString().padLeft(2, '0')}:00';
    Future<void> horario() async {
      final desde = await showTimePicker(
        context: context,
        helpText: 'Avisos desde',
        initialTime: TimeOfDay(hour: a.desde, minute: 0),
      );
      if (desde == null || !context.mounted) return;
      final hasta = await showTimePicker(
        context: context,
        helpText: 'Avisos hasta',
        initialTime: TimeOfDay(hour: a.hasta, minute: 0),
      );
      if (hasta == null) return;
      await cambiar(a.copyWith(desde: desde.hour, hasta: hasta.hour));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Avisos'),
        _Grupo(
          children: [
            _Opcion(
              icono: Icons.local_fire_department_outlined,
              titulo: 'Llegó gas a mis zonas',
              trailing: Switch(
                value: a.gasEnZona,
                onChanged: (v) => cambiar(a.copyWith(gasEnZona: v)),
              ),
            ),
            _Opcion(
              icono: Icons.reply_rounded,
              titulo: state.esNegocio
                  ? 'Opiniones nuevas'
                  : 'Respuestas a mis quejas',
              trailing: Switch(
                value: a.respuestas,
                onChanged: (v) => cambiar(a.copyWith(respuestas: v)),
              ),
            ),
            _Opcion(
              icono: Icons.sell_outlined,
              titulo: 'Cambios de precio',
              trailing: Switch(
                value: a.precios,
                onChanged: (v) => cambiar(a.copyWith(precios: v)),
              ),
            ),
            _Opcion(
              icono: Icons.bedtime_outlined,
              titulo: 'Horario de avisos',
              valor: '${h(a.desde)} – ${h(a.hasta)}',
              onTap: horario,
            ),
          ],
        ),
      ],
    );
  }
}

/// Miniaturas de los dos temas.
class _Temas extends StatelessWidget {
  const _Temas();
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    Widget mini(Palette tema, String nombre, bool oscuro) {
      final activo = state.modoOscuro == oscuro;
      final tt = AppType(tema);
      return Expanded(
        child: Semantics(
          button: true,
          selected: activo,
          child: InkWell(
            borderRadius: BorderRadius.circular(Space.rCard),
            onTap: () => state.cambiarTema(oscuro),
            child: AnimatedContainer(
              duration: motion(context, AppMotion.fast),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Space.rCard),
                border: Border.all(
                  color: activo ? p.accent : p.border,
                  width: activo ? 2 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Miniatura ilustrativa: no crece con el tamaño de letra.
                  ExcludeSemantics(
                    child: MediaQuery.withNoTextScaling(
                      child: Container(
                        height: 64,
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: tema.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: tema.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Hola,', style: tt.display(13)),
                            Text(
                              'tu zona',
                              style: tt
                                  .display(13)
                                  .copyWith(color: tema.accent),
                            ),
                            const Spacer(),
                            Container(height: 4, width: 36, color: tema.accent),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          nombre,
                          style: t.body(13, 600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (activo)
                        Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: p.accent,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        mini(Palette.crema, 'Crema editorial', false),
        const SizedBox(width: Space.m),
        mini(Palette.terminal, 'Terminal neón', true),
      ],
    );
  }
}
