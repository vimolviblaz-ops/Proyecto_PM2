import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../main.dart';
import '../models/punto_distribucion.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_field.dart';
import '../widgets/common/pill_chip.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/status_pill.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'cuenta_screens.dart';
import 'home_shell.dart';
import 'opiniones.dart';
import 'punto_form_screen.dart';

/// Inicio del rol negocio: su tienda, su stock por sección, sus datos de
/// contacto y lo que opinan sus clientes.
class MiTiendaScreen extends StatefulWidget {
  const MiTiendaScreen({super.key});
  @override
  State<MiTiendaScreen> createState() => _MiTiendaScreenState();
}

class _MiTiendaScreenState extends State<MiTiendaScreen> {
  /// Cambios de stock sin guardar (sección → estado, o '' si no se vende).
  final _stock = <String, String>{};
  bool _guardando = false;

  Future<void> _registrar() async {
    final nueva = await Navigator.push<PuntoDistribucion>(
      context,
      appRoute(context, const PuntoFormScreen()),
    );
    if (nueva != null && mounted) {
      mostrarMensaje(
        context,
        'Tienda registrada. La administración la verificará pronto.',
      );
    }
  }

  Future<void> _editar(PuntoDistribucion tienda) async {
    final ok = await Navigator.push<PuntoDistribucion>(
      context,
      appRoute(context, PuntoFormScreen(punto: tienda)),
    );
    if (ok != null && mounted) mostrarMensaje(context, 'Datos actualizados');
  }

  Future<void> _estado(String estado) async {
    try {
      await AppScope.read(context).actualizarMiTienda(estado: estado);
      if (mounted) {
        mostrarMensaje(
          context,
          'Tu tienda ahora figura como «${etiquetaEstado(estado)}»',
        );
      }
    } catch (e) {
      if (mounted) mostrarMensaje(context, 'No se pudo guardar: $e');
    }
  }

  Future<void> _guardarStock(PuntoDistribucion tienda) async {
    final inventario = {...tienda.inventario};
    _stock.forEach(
      (s, e) => e.isEmpty ? inventario.remove(s) : inventario[s] = e,
    );
    setState(() => _guardando = true);
    try {
      await AppScope.read(context).actualizarMiTienda(
        inventario: inventario..remove(tienda.seccionPrincipal),
        estado: _stock[tienda.seccionPrincipal]?.isNotEmpty == true
            ? _stock[tienda.seccionPrincipal]
            : null,
      );
      _stock.clear();
      if (mounted) mostrarMensaje(context, 'Stock actualizado');
    } catch (e) {
      if (mounted) mostrarMensaje(context, 'No se pudo guardar: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.type;
    final p = context.palette;
    final u = state.usuario!;
    final tienda = state.miTienda;
    var i = 0;
    Widget r(Widget w) => Reveal(index: i++, child: w);

    if (tienda == null) {
      return TabScroll(
        onRefresh: state.sincronizar,
        children: [
          r(
            ScreenHeader(
              title: 'Hola, ${u.primerNombre}. Registra tu tienda',
              highlight: 'tu tienda',
              subtitle: Text(
                'Con tu tienda en AbastoZona los vecinos ven tu stock real, tu horario y tu teléfono. La administración la verifica antes de mostrar el sello.',
                style: t.secondary(15),
              ),
            ),
          ),
          const SizedBox(height: Space.xl),
          if (state.cargando && state.puntos.isEmpty)
            const Center(child: CircularProgressIndicator())
          else
            r(
              AppButton(
                label: 'Registrar mi tienda',
                icon: Icons.add_business_outlined,
                onPressed: state.puedeRegistrarPuntos ? _registrar : null,
              ),
            ),
        ],
      );
    }

    final promedio = state.promedioDe(tienda.id!);
    final resenas = state.resenasDe(tienda.id!);
    final quejasAbiertas = state
        .quejasDe(tienda.id!)
        .where((q) => !q.respondida)
        .length;
    final sinResponder = resenas.where((x) => !x.respondida).length;
    final reportes = state.reportesDe(tienda.id!);
    final actual = {for (final (s, e) in tienda.secciones) s: e};

    return TabScroll(
      onRefresh: state.sincronizar,
      children: [
        r(
          ScreenHeader(
            title: 'Mi tienda',
            highlight: 'tienda',
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${tienda.nombre} · ${tienda.zona}',
                  style: t.body(16, 650),
                ),
                const SizedBox(height: 6),
                _Sello(verificada: tienda.verificado),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.l),
        if (!state.puedePublicar) ...[
          r(
            SurfaceCard(
              borderColor: p.accentStrong,
              onTap: () => Navigator.push(
                context,
                appRoute(context, const ContratoScreen()),
              ),
              child: Row(
                children: [
                  Icon(
                    state.contratoSuspendido
                        ? Icons.gpp_bad_outlined
                        : Icons.draw_outlined,
                    color: p.accentStrong,
                  ),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: Text(
                      state.contratoSuspendido
                          ? 'Tu contrato está suspendido. La administración revisa tu tienda: no puedes publicar stock ni precios.'
                          : 'Firma el contrato de afiliación para publicar stock y precios.',
                      style: t.body(14, 550),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textSecondary),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.l),
        ],
        r(
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 560 ? 4 : 2;
              final w = (c.maxWidth - 10 * (cols - 1)) / cols;
              final datos = [
                (
                  'Calificación',
                  promedio == null ? '—' : promedio.toStringAsFixed(1),
                  Icons.star_rounded,
                ),
                ('Reseñas', '${resenas.length}', Icons.rate_review_outlined),
                (
                  'Quejas abiertas',
                  '$quejasAbiertas',
                  Icons.report_problem_outlined,
                ),
                ('Reportes', '${reportes.length}', Icons.campaign_outlined),
              ];
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final d in datos)
                    SizedBox(
                      width: w,
                      child: SurfaceCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(d.$3, color: p.accent, size: 20),
                            const SizedBox(height: 4),
                            Text(
                              d.$2,
                              style: t
                                  .number(30)
                                  .copyWith(color: p.textPrimary),
                            ),
                            Text(
                              t.caps(d.$1),
                              style: t.label(),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        if (sinResponder + quejasAbiertas > 0) ...[
          const SizedBox(height: Space.m),
          r(
            SurfaceCard(
              borderColor: p.accent,
              onTap: () => HomeShell.of(context)?.irA('Clientes'),
              child: Row(
                children: [
                  Icon(Icons.forum_outlined, color: p.accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Por responder: ${sinResponder == 1 ? '1 reseña' : '$sinResponder reseñas'} y ${quejasAbiertas == 1 ? '1 queja' : '$quejasAbiertas quejas'}.',
                      style: t.body(14, 600),
                    ),
                  ),
                  Icon(Icons.arrow_forward_rounded, color: p.textSecondary),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: Space.xl),
        r(const SectionLabel('Estado general de la tienda')),
        r(
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in estados)
                PillChip(
                  label: etiquetaEstado(e),
                  dotColor: p.estado(e),
                  selected: tienda.estado == e,
                  onTap: tienda.estado == e ? null : () => _estado(e),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        r(
          Text(
            'Actualizado ${haceCuanto(tienda.fechaActualizacion)}. Los vecinos que guardaron ${tienda.zona} reciben un aviso cuando cambias el estado.',
            style: t.secondary(13),
          ),
        ),
        const SizedBox(height: Space.xl),
        r(const SectionLabel('Stock por sección')),
        for (final s in seccionesBodega)
          r(
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s == tienda.seccionPrincipal ? '$s (principal)' : s,
                    style: t.body(14, 650),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final e in [
                        ...estados,
                        if (s != tienda.seccionPrincipal) '',
                      ])
                        PillChip(
                          label: e.isEmpty ? 'No vendo' : etiquetaEstado(e),
                          dotColor: e.isEmpty ? null : p.estado(e),
                          selected: (_stock[s] ?? actual[s] ?? '') == e,
                          onTap: () => setState(() => _stock[s] = e),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        r(
          AppButton(
            label: _stock.isEmpty ? 'Stock al día' : 'Guardar stock',
            icon: Icons.inventory_2_outlined,
            busy: _guardando,
            onPressed: _stock.isEmpty ? null : () => _guardarStock(tienda),
          ),
        ),
        const SizedBox(height: Space.xl),
        r(const SectionLabel('Horario y contacto')),
        r(
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final d in [
                  (Icons.schedule_rounded, tienda.horario),
                  (Icons.call_outlined, tienda.telefono),
                  (Icons.place_outlined, tienda.direccion),
                  (
                    Icons.sell_outlined,
                    'Precio de referencia: Bs ${tienda.precio.toStringAsFixed(2)}',
                  ),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(d.$1, size: 18, color: p.accent),
                        const SizedBox(width: 10),
                        Expanded(child: Text(d.$2, style: t.body(14))),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    AppButton(
                      label: 'Editar datos',
                      icon: Icons.edit_outlined,
                      secondary: true,
                      expand: false,
                      onPressed: () => _editar(tienda),
                    ),
                    AppButton(
                      label: 'Ver como comprador',
                      icon: Icons.visibility_outlined,
                      secondary: true,
                      expand: false,
                      onPressed: () =>
                          HomeShell.of(context)?.abrirDetalle(tienda),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (reportes.isNotEmpty) ...[
          const SizedBox(height: Space.xl),
          r(const SectionLabel('Lo último que reportaron los vecinos')),
          for (final rep in reportes.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SurfaceCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(iconoEstado(rep.estado), color: p.estado(rep.estado)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${etiquetaEstado(rep.estado)} · ${rep.autor.isEmpty ? 'anónimo' : rep.autor} · ${haceCuanto(rep.fecha)}',
                        style: t.body(14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _Sello extends StatelessWidget {
  const _Sello({required this.verificada});
  final bool verificada;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final color = verificada ? p.success : p.warning;
    return Tooltip(
      message: verificada
          ? 'La administración verificó tu tienda'
          : 'La administración todavía no revisó tu tienda',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            verificada ? Icons.verified_rounded : Icons.hourglass_top_rounded,
            color: color,
            size: 18,
          ),
          const SizedBox(width: 4),
          Text(
            t.caps(verificada ? 'verificada' : 'en revisión'),
            style: t.label(color: color),
          ),
        ],
      ),
    );
  }
}

/// Pestaña «Clientes» del negocio: reseñas y quejas de su tienda, para
/// responderlas.
class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});
  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  int _seccion = 0;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.type;
    final tienda = state.miTienda;
    return TabScroll(
      onRefresh: state.sincronizar,
      children: [
        ScreenHeader(
          title: 'Tus clientes opinan',
          highlight: 'opinan',
          subtitle: Text(
            'Responde con amabilidad: tu respuesta se ve debajo de cada reseña y le llega al vecino como aviso.',
            style: t.secondary(15),
          ),
        ),
        const SizedBox(height: Space.l),
        if (tienda == null)
          Text(
            'Cuando registres tu tienda, aquí verás sus reseñas y quejas.',
            style: t.secondary(14),
          )
        else ...[
          Segmented(
            options: const [
              ('Reseñas', Icons.rate_review_outlined),
              ('Quejas', Icons.report_problem_outlined),
            ],
            value: _seccion,
            onChanged: (v) => setState(() => _seccion = v),
          ),
          const SizedBox(height: Space.l),
          if (_seccion == 0)
            ResenasGestion(puntoId: tienda.id)
          else
            QuejasAdmin(puntoId: tienda.id),
        ],
      ],
    );
  }
}
