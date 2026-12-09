import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/editor_window.dart';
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

/// Perfil y ajustes: tema, zona principal, historial de reportes y sesión.
class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final u = state.usuario!;
    var i = 0;
    Widget r(Widget w) => Reveal(index: i++, child: w);

    return TabScroll(
      children: [
        r(const ScreenHeader(step: 5, title: 'Tu perfil', highlight: 'perfil')),
        const SizedBox(height: Space.xl),
        r(
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: p.accent,
                child: Text(
                  u.esInvitado ? '?' : u.iniciales,
                  style: t.hero(24).copyWith(color: p.onAccent),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.nombre, style: t.cardTitle(24)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: u.esAdmin ? p.accent : p.surfaceElevated,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        t.caps('Rol · ${Rol.etiqueta(u.rolEfectivo)}'),
                        style: t.label(
                          color: u.esAdmin ? p.onAccent : p.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      u.esInvitado
                          ? 'Explorando sin cuenta'
                          : '${u.email} · ${u.esComunidad ? 'Comunidad' : 'Cuenta local'}',
                      style: t.secondary(13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.l),
        r(_Permisos(rol: u.rolEfectivo)),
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
        r(
          EditorWindow(
            tab: 'ajustes',
            footer: state.esComunidad ? 'comunidad' : 'sqlite local',
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                _Fila(
                  numero: '01',
                  titulo: 'Tema',
                  valor: state.modoOscuro ? 'Terminal neón' : 'Crema editorial',
                  trailing: Switch(
                    value: state.modoOscuro,
                    onChanged: state.cambiarTema,
                  ),
                  onTap: () => state.cambiarTema(!state.modoOscuro),
                ),
                _Fila(
                  numero: '02',
                  titulo: 'Zona principal',
                  valor: u.zona,
                  onTap: () => _elegirZona(context),
                ),
                _Fila(
                  numero: '03',
                  titulo: 'Mis reportes',
                  valor:
                      '${state.reportes.length} · ${state.pendientes} en cola',
                  onTap: () => _historial(context),
                ),
                _Fila(
                  numero: '04',
                  titulo: 'Sonido de avisos',
                  valor: state.sonido ? 'Activado' : 'Silencio',
                  trailing: Switch(
                    value: state.sonido,
                    onChanged: state.cambiarSonido,
                  ),
                  onTap: () => state.cambiarSonido(!state.sonido),
                ),
                _Fila(
                  numero: '05',
                  titulo: 'Ver tutorial',
                  valor: '',
                  onTap: () => Navigator.push(
                    context,
                    fadeRoute(context, const TutorialScreen()),
                  ),
                ),
                _Fila(
                  numero: '06',
                  titulo: 'Almacenamiento',
                  valor: state.esComunidad
                      ? 'API Comunidad + caché'
                      : (state.repo.persistente ? 'SQLite' : 'Memoria'),
                ),
                _Fila(
                  numero: '07',
                  titulo: u.esInvitado ? 'Iniciar sesión' : 'Cerrar sesión',
                  valor: '',
                  peligro: !u.esInvitado,
                  onTap: () async {
                    final nav = Navigator.of(context);
                    final ruta = appRoute<void>(context, const LoginScreen());
                    await state.cerrarSesion();
                    nav.pushAndRemoveUntil(ruta, (_) => false);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.xxl),
        r(const SectionLabel('Equipo AbastoZona · Univalle')),
        for (final (k, m) in equipo.indexed)
          r(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(Space.l),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(Space.rCard),
                  boxShadow: p.cardShadow,
                  border: p.dark ? Border.all(color: p.border) : null,
                ),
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
            ),
          ),
        const SizedBox(height: Space.l),
        Text(
          'AbastoZona 2.0 · Programación Móvil · Universidad Privada del Valle. Los puntos de ejemplo son ficticios.',
          style: t.secondary(12),
        ),
      ],
    );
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

class _Fila extends StatelessWidget {
  const _Fila({
    required this.numero,
    required this.titulo,
    required this.valor,
    this.trailing,
    this.onTap,
    this.peligro = false,
  });
  final String numero, titulo, valor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool peligro;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(Space.rRow),
        child: InkWell(
          borderRadius: BorderRadius.circular(Space.rRow),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Text(
                    numero,
                    style: t.mono(12, 600).copyWith(color: p.accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      titulo,
                      style: t
                          .mono(13, 600)
                          .copyWith(
                            color: peligro ? p.accentStrong : p.textPrimary,
                          ),
                    ),
                  ),
                  if (valor.isNotEmpty)
                    Flexible(
                      child: Text(
                        valor,
                        style: t.mono(12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  if (trailing != null) ...[
                    const SizedBox(width: 8),
                    trailing!,
                  ],
                  if (trailing == null && onTap != null)
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: p.textSecondary,
                    ),
                ],
              ),
            ),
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
        'Crea una cuenta para reportar, opinar y guardar zonas',
      ],
      _ => const [
        'Busca insumos por zona, tipo y estado',
        'Reporta el estado real de cada punto',
        'Deja reseñas y quejas formales',
        'Guarda zonas y recibe avisos cuando cambian',
      ],
    };
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.caps('Lo que puede hacer tu cuenta'),
            style: t.label(color: p.accent),
          ),
          const SizedBox(height: 8),
          for (final x in lista)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_rounded, size: 18, color: p.success),
                  const SizedBox(width: 8),
                  Expanded(child: Text(x, style: t.body(14))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
