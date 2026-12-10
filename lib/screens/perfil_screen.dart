import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/pill_chip.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/status_pill.dart';
import '../widgets/effects/staggered_entrance.dart';
import '../models/usuario.dart';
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

/// Mi cuenta: quién soy, mi actividad, mis preferencias y la sesión.
class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final u = state.usuario!;
    var i = 0;
    Widget r(Widget w) => Reveal(index: i++, child: w);

    return TabScroll(
      children: [
        r(const ScreenHeader(step: 5, title: 'Mi cuenta', highlight: 'cuenta')),
        const SizedBox(height: Space.xl),

        // 1. Quién soy
        r(
          u.esInvitado
              ? const _TarjetaInvitado()
              : _TarjetaUsuario(usuario: u, onZona: () => _elegirZona(context)),
        ),

        // 2. Mi actividad en números
        if (!u.esInvitado) ...[
          const SizedBox(height: Space.m),
          r(
            Row(
              children: [
                Expanded(
                  child: _Dato(
                    numero: state.reportes.length,
                    texto: 'Reportes',
                    icono: Icons.campaign_outlined,
                    onTap: () => _historial(context),
                  ),
                ),
                const SizedBox(width: Space.s),
                Expanded(
                  child: _Dato(
                    numero: state.pendientes,
                    texto: 'En cola',
                    icono: Icons.cloud_upload_outlined,
                  ),
                ),
                const SizedBox(width: Space.s),
                Expanded(
                  child: _Dato(
                    numero: state.favoritas.length,
                    texto: 'Zonas',
                    icono: Icons.favorite_border_rounded,
                    onTap: () => HomeShell.of(context)?.irA('Mis zonas'),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (u.esAdmin) ...[
          const SizedBox(height: Space.l),
          r(
            AppButton(
              label: 'Panel de administración',
              icon: Icons.admin_panel_settings_outlined,
              onPressed: () => Navigator.push(
                context,
                appRoute(context, const AdminScreen()),
              ),
            ),
          ),
        ],

        const SizedBox(height: Space.xl),
        r(_Permisos(rol: u.rolEfectivo)),

        // 3. Preferencias
        const SizedBox(height: Space.xl),
        r(const SectionLabel('Preferencias')),
        r(
          _Grupo(
            children: [
              _Opcion(
                icono: state.modoOscuro
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                titulo: 'Tema',
                valor: state.modoOscuro ? 'Terminal neón' : 'Crema editorial',
                trailing: Switch(
                  value: state.modoOscuro,
                  onChanged: state.cambiarTema,
                ),
                onTap: () => state.cambiarTema(!state.modoOscuro),
              ),
              _Opcion(
                icono: state.sonido
                    ? Icons.volume_up_outlined
                    : Icons.volume_off_outlined,
                titulo: 'Sonido de avisos',
                valor: state.sonido ? 'Activado' : 'Silencio',
                trailing: Switch(
                  value: state.sonido,
                  onChanged: state.cambiarSonido,
                ),
                onTap: () => state.cambiarSonido(!state.sonido),
              ),
              _Opcion(
                icono: Icons.place_outlined,
                titulo: 'Zona principal',
                valor: u.zona,
                onTap: () => _elegirZona(context),
              ),
            ],
          ),
        ),

        // 4. Actividad
        if (!u.esInvitado) ...[
          const SizedBox(height: Space.xl),
          r(const SectionLabel('Actividad')),
          r(
            _Grupo(
              children: [
                _Opcion(
                  icono: Icons.history_rounded,
                  titulo: 'Mis reportes',
                  valor: state.pendientes > 0
                      ? '${state.pendientes} sin enviar'
                      : '${state.reportes.length}',
                  onTap: () => _historial(context),
                ),
                _Opcion(
                  icono: Icons.favorite_border_rounded,
                  titulo: 'Zonas guardadas',
                  valor: '${state.favoritas.length}',
                  onTap: () => HomeShell.of(context)?.irA('Mis zonas'),
                ),
              ],
            ),
          ),
        ],

        // 5. Ayuda y datos
        const SizedBox(height: Space.xl),
        r(const SectionLabel('Ayuda y datos')),
        r(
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
                icono: Icons.storage_rounded,
                titulo: 'Almacenamiento',
                valor: state.esComunidad
                    ? 'API Comunidad + caché'
                    : (state.repo.persistente ? 'SQLite' : 'Memoria'),
              ),
              _Opcion(
                icono: state.enLinea
                    ? Icons.wifi_rounded
                    : Icons.wifi_off_rounded,
                titulo: 'Conexión',
                valor: state.enLinea
                    ? 'En línea'
                    : 'Sin conexión${state.ultimaSync == null ? '' : ' · ${_fecha(state.ultimaSync!)}'}',
              ),
              _Opcion(
                icono: Icons.groups_outlined,
                titulo: 'Equipo AbastoZona',
                valor: 'Univalle',
                onTap: () => _equipo(context),
              ),
            ],
          ),
        ),

        // 6. Sesión
        if (!u.esInvitado) ...[
          const SizedBox(height: Space.xl),
          r(
            AppButton(
              label: 'Cerrar sesión',
              icon: Icons.logout_rounded,
              secondary: true,
              onPressed: () => _cerrarSesion(context),
            ),
          ),
        ],
        const SizedBox(height: Space.l),
        Text(
          'AbastoZona 2.0 · Programación Móvil · Universidad Privada del Valle. Los puntos de ejemplo son ficticios.',
          textAlign: TextAlign.center,
          style: context.type.secondary(12),
        ),
      ],
    );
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
    return SurfaceCard(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                texto: u.esComunidad ? 'Comunidad' : 'Cuenta local',
              ),
            ],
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
          Text(t.caps(texto), style: t.label(size: 11)),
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
  });
  final IconData icono;
  final String titulo, valor;
  final Widget? trailing;
  final VoidCallback? onTap;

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
                  color: p.accent.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icono, size: 17, color: p.accent),
              ),
              const SizedBox(width: Space.m),
              Expanded(child: Text(titulo, style: t.body(15, 550))),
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
