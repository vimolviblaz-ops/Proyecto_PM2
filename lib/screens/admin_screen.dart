import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/punto_distribucion.dart';
import '../models/reporte.dart';
import '../models/usuario.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/pill_chip.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/status_pill.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'opiniones.dart';
import 'punto_form_screen.dart';

/// Panel del administrador: resumen del catálogo, gestión de puntos,
/// todos los reportes con su autor y asignación de roles.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, this.enPestana = false});

  /// true cuando se muestra como pestaña «Gestión» (sin botón de volver).
  final bool enPestana;
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _seccion = 0;
  late Future<List<Reporte>> _reportes;
  late Future<List<Usuario>> _usuarios;

  @override
  void initState() {
    super.initState();
    _recargar();
  }

  void _recargar() {
    final state = AppScope.read(context);
    _reportes = state.reportesAdmin();
    _usuarios = state.esComunidad
        ? Future.value(const <Usuario>[])
        : state.usuariosLocales();
  }

  Future<void> _editar([PuntoDistribucion? punto]) async {
    final guardado = await Navigator.push<PuntoDistribucion>(
      context,
      appRoute(context, PuntoFormScreen(punto: punto)),
    );
    if (guardado != null && mounted) {
      mostrarMensaje(
        context,
        punto == null ? 'Punto registrado' : 'Punto actualizado',
      );
    }
  }

  Future<void> _retirar(PuntoDistribucion punto) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('¿Retirar «${punto.nombre}»?'),
        content: const Text(
          'Dejará de verse en la lista y el mapa. Los reportes anteriores se conservan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Retirar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await AppScope.read(context).eliminarPunto(punto);
      if (mounted) mostrarMensaje(context, 'Punto retirado');
    } catch (e) {
      if (mounted) mostrarMensaje(context, 'No se pudo retirar: $e');
    }
  }

  Future<void> _cambiarRol(Usuario u, String rol) async {
    try {
      await AppScope.read(context).cambiarRol(u.id, rol);
      if (!mounted) return;
      setState(_recargar);
      mostrarMensaje(
        context,
        '${u.primerNombre} ahora es ${Rol.etiqueta(rol)}',
      );
    } catch (e) {
      if (mounted) mostrarMensaje(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.type;
    final p = context.palette;
    int cuenta(String e) => state.puntos.where((x) => x.estado == e).length;
    var i = 0;
    Widget r(Widget w) => Reveal(index: i++, child: w);

    final secciones = switch (_seccion) {
      0 => _puntos(state.puntos),
      1 => _listaReportes(),
      2 => const QuejasAdmin(),
      3 => const ResenasGestion(),
      _ => _listaUsuarios(state.esComunidad, state.usuario!),
    };

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              await state.cargar();
              if (mounted) setState(_recargar);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                Space.s,
                Space.screen,
                Space.xxl,
              ),
              children: [
                MaxWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      r(
                        ScreenHeader(
                          title: 'Panel de administración',
                          highlight: 'administración',
                          leading: widget.enPestana
                              ? null
                              : IconButton(
                                  tooltip: 'Volver',
                                  onPressed: () => Navigator.maybePop(context),
                                  icon: const Icon(Icons.arrow_back_rounded),
                                ),
                          trailing: widget.enPestana
                              ? null
                              : Text(
                                  t.caps(
                                    state.esComunidad
                                        ? 'comunidad'
                                        : 'dispositivo',
                                  ),
                                  style: t.label(color: p.accent),
                                ),
                          subtitle: Text(
                            'Gestiona el catálogo, verifica tiendas, modera reseñas, responde quejas y asigna roles.',
                            style: t.secondary(15),
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.l),
                      r(
                        LayoutBuilder(
                          builder: (context, c) {
                            final columnas = c.maxWidth >= 560 ? 4 : 2;
                            final ancho =
                                (c.maxWidth - 10 * (columnas - 1)) / columnas;
                            final datos = [
                              ('Puntos', state.puntos.length, p.accent),
                              (
                                'Disponibles',
                                cuenta('Disponible'),
                                p.estado('Disponible'),
                              ),
                              (
                                'Poco stock',
                                cuenta('Poco stock'),
                                p.estado('Poco stock'),
                              ),
                              (
                                'Agotados',
                                cuenta('Agotado'),
                                p.estado('Agotado'),
                              ),
                            ];
                            return Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final d in datos)
                                  SizedBox(
                                    width: ancho,
                                    child: _Dato(d.$1, d.$2, d.$3),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: Space.xl),
                      r(
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final (k, o) in const [
                              ('Puntos', Icons.storefront_outlined),
                              ('Reportes', Icons.campaign_outlined),
                              ('Quejas', Icons.report_problem_outlined),
                              ('Reseñas', Icons.rate_review_outlined),
                              ('Usuarios', Icons.manage_accounts_outlined),
                            ].indexed)
                              PillChip(
                                label: o.$1,
                                icon: o.$2,
                                selected: _seccion == k,
                                onTap: () => setState(() {
                                  _seccion = k;
                                  _recargar();
                                }),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Space.l),
                      AnimatedSwitcher(
                        duration: motion(context, AppMotion.normal),
                        child: KeyedSubtree(
                          key: ValueKey(_seccion),
                          child: secciones,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _puntos(List<PuntoDistribucion> puntos) {
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton(
          label: 'Registrar punto nuevo',
          icon: Icons.add_location_alt_outlined,
          onPressed: _editar,
        ),
        const SizedBox(height: Space.l),
        if (puntos.isEmpty)
          Text('No hay puntos en el catálogo.', style: t.secondary(14)),
        for (final (k, punto) in puntos.indexed)
          Reveal(
            index: k.clamp(0, 8),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SurfaceCard(
                padding: const EdgeInsets.fromLTRB(Space.l, 12, 4, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(punto.nombre, style: t.body(15, 650)),
                          const SizedBox(height: 2),
                          Text(
                            '${punto.zona} · ${punto.tipoInsumo} · Bs ${punto.precio.toStringAsFixed(2)}',
                            style: t.secondary(12.5),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              StatusPill(punto.estado),
                              Text(
                                context.type.caps(
                                  punto.verificado
                                      ? 'verificada'
                                      : 'sin verificar',
                                ),
                                style: context.type.label(
                                  color: punto.verificado
                                      ? context.palette.success
                                      : context.palette.warning,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: punto.verificado
                          ? 'Quitar verificación de ${punto.nombre}'
                          : 'Verificar ${punto.nombre}',
                      onPressed: () =>
                          AppScope.read(context)
                              .verificarPunto(punto, !punto.verificado),
                      icon: Icon(
                        punto.verificado
                            ? Icons.verified_rounded
                            : Icons.verified_outlined,
                        color: punto.verificado
                            ? context.palette.success
                            : null,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Editar ${punto.nombre}',
                      onPressed: () => _editar(punto),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Retirar ${punto.nombre}',
                      onPressed: () => _retirar(punto),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _listaReportes() {
    final t = context.type;
    final p = context.palette;
    return FutureBuilder<List<Reporte>>(
      future: _reportes,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError) {
          return Text(
            'No se pudieron cargar los reportes: ${snap.error}',
            style: t.secondary(14),
          );
        }
        final lista = snap.data!;
        if (lista.isEmpty) {
          return Text(
            'Todavía nadie reportó un estado.',
            style: t.secondary(14),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t.caps('${lista.length} reportes'),
              style: t.label(color: p.accent),
            ),
            const SizedBox(height: 8),
            for (final (k, rep) in lista.indexed)
              Reveal(
                index: k.clamp(0, 8),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SurfaceCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          iconoEstado(rep.estado),
                          color: p.estado(rep.estado),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(rep.nombre, style: t.body(15, 650)),
                              Text(
                                '${rep.zona} · ${etiquetaEstado(rep.estado)} · ${_fecha(rep.fecha)}',
                                style: t.secondary(12.5),
                              ),
                              Text(
                                'Por ${rep.autor.isEmpty ? 'anónimo' : rep.autor}',
                                style: t.mono(12).copyWith(color: p.accent),
                              ),
                              if (rep.detalles.isNotEmpty)
                                Text(
                                  rep.detalles.join(' · '),
                                  style: t.secondary(12.5),
                                ),
                              if (rep.comentario.isNotEmpty)
                                Text('«${rep.comentario}»', style: t.body(14)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _listaUsuarios(bool comunidad, Usuario yo) {
    final t = context.type;
    final p = context.palette;
    if (comunidad) {
      return SurfaceCard(
        child: Text(
          'En Comunidad los administradores se asignan en el servidor con la variable ABASTO_ADMIN_EMAILS, para que nadie pueda darse permisos desde la app.',
          style: t.body(15),
        ),
      );
    }
    return FutureBuilder<List<Usuario>>(
      future: _usuarios,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Cuentas creadas en este dispositivo. Tu propio rol no se puede cambiar, así siempre queda un administrador.',
              style: t.secondary(14),
            ),
            const SizedBox(height: Space.m),
            for (final (k, u) in snap.data!.indexed)
              Reveal(
                index: k.clamp(0, 8),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: u.esAdmin
                                  ? p.accent
                                  : p.surfaceElevated,
                              child: Text(
                                u.iniciales,
                                style: t
                                    .body(13, 700)
                                    .copyWith(
                                      color: u.esAdmin
                                          ? p.onAccent
                                          : p.textPrimary,
                                    ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    u.id == yo.id
                                        ? '${u.nombre} (tú)'
                                        : u.nombre,
                                    style: t.body(15, 650),
                                  ),
                                  Text(
                                    '${u.email} · ${u.zona}',
                                    style: t.secondary(12.5),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final rol in Rol.todos)
                              PillChip(
                                label: Rol.etiqueta(rol),
                                selected: u.rol == rol,
                                onTap: u.id == yo.id || u.rol == rol
                                    ? null
                                    : () => _cambiarRol(u, rol),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  static String _fecha(DateTime f) =>
      '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')} '
      '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';
}

class _Dato extends StatelessWidget {
  const _Dato(this.etiqueta, this.valor, this.color);
  final String etiqueta;
  final int valor;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return SizedBox(
      child: SurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: valor.toDouble()),
              duration: motion(context, AppMotion.slow),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => Text(
                v.round().toString().padLeft(2, '0'),
                style: t.number(32).copyWith(color: color),
              ),
            ),
            Text(t.caps(etiqueta), style: t.label()),
          ],
        ),
      ),
    );
  }
}
