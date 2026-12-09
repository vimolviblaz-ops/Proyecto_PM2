import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../main.dart';
import '../models/comunidad.dart';
import '../models/punto_distribucion.dart';
import '../models/usuario.dart';
import '../services/descarga.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/ranking_bar.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/status_pill.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'home_shell.dart';

/// Inicio del administrador: indicadores, gráficos, tiendas por verificar
/// y exportación del catálogo.
class PanelAdminScreen extends StatefulWidget {
  const PanelAdminScreen({super.key});
  @override
  State<PanelAdminScreen> createState() => _PanelAdminScreenState();
}

class _PanelAdminScreenState extends State<PanelAdminScreen> {
  late Future<List<Usuario>> _usuarios;

  @override
  void initState() {
    super.initState();
    final state = AppScope.read(context);
    _usuarios = state.esComunidad
        ? Future.value(const <Usuario>[])
        : state.usuariosLocales();
  }

  Future<void> _exportar() async {
    final state = AppScope.read(context);
    final csv = state.exportarCsv();
    final hoy = DateTime.now().toIso8601String().substring(0, 10);
    final bajado = descargarTexto(
      'abastozona_catalogo_$hoy.csv',
      csv,
      'text/csv;charset=utf-8',
    );
    if (!bajado) await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    mostrarMensaje(
      context,
      bajado
          ? 'Descargado: ${state.puntos.length} puntos en CSV (ábrelo con Excel)'
          : 'CSV copiado: pégalo en Excel o en un correo',
    );
  }

  Future<void> _verificar(PuntoDistribucion punto, bool si) async {
    try {
      await AppScope.read(context).verificarPunto(punto, si);
      if (mounted) {
        mostrarMensaje(
          context,
          si
              ? '${punto.nombre} verificada'
              : '${punto.nombre} vuelve a revisión',
        );
      }
    } catch (e) {
      if (mounted) mostrarMensaje(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.type;
    final p = context.palette;
    var i = 0;
    Widget r(Widget w) => Reveal(index: i++, child: w);

    final puntos = state.puntos;
    final quejasAbiertas = state.quejas.where((q) => !q.respondida).length;
    final visibles = state.resenas.where((x) => !x.oculta).toList();
    final promedio = visibles.isEmpty
        ? null
        : visibles.fold<int>(0, (s, x) => s + x.estrellas) / visibles.length;
    final pendientes = state.porVerificar;
    final shell = HomeShell.of(context);

    return TabScroll(
      onRefresh: () async {
        await state.sincronizar();
        if (mounted) setState(() => _usuarios = state.usuariosLocales());
      },
      children: [
        r(
          ScreenHeader(
            title: 'Resumen general de Cochabamba',
            highlight: 'Cochabamba',
            subtitle: Text(
              'Estado del abastecimiento, participación de los vecinos y tiendas por revisar.',
              style: t.secondary(15),
            ),
          ),
        ),
        const SizedBox(height: Space.l),
        r(
          _Indicadores(
            datos: [
              (
                'Puntos registrados',
                '${puntos.length}',
                Icons.storefront_outlined,
              ),
              (
                'Por verificar',
                '${pendientes.length}',
                Icons.hourglass_top_rounded,
              ),
              (
                'Quejas abiertas',
                '$quejasAbiertas',
                Icons.report_problem_outlined,
              ),
              (
                'Calificación media',
                promedio == null ? '—' : promedio.toStringAsFixed(1),
                Icons.star_rounded,
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.xl),
        r(
          _Tarjeta(
            titulo: 'Estado del abastecimiento por zona',
            child: _EstadoPorZona(puntos: puntos),
          ),
        ),
        const SizedBox(height: Space.l),
        r(
          _Tarjeta(
            titulo: 'Participación de los vecinos, últimos 7 días',
            child: _Actividad(
              fechas: [
                for (final x in state.reportes) x.fecha,
                for (final x in state.resenas) x.fecha,
                for (final x in state.quejas) x.fecha,
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.l),
        r(
          LayoutBuilder(
            builder: (context, c) {
              final dos = c.maxWidth >= 720;
              final motivos = _QuejasPorMotivo(quejas: state.quejas);
              final roles = FutureBuilder<List<Usuario>>(
                future: _usuarios,
                builder: (context, snap) => _UsuariosPorRol(
                  usuarios: snap.data,
                  comunidad: state.esComunidad,
                ),
              );
              final a = _Tarjeta(titulo: 'Quejas por motivo', child: motivos);
              final b = _Tarjeta(titulo: 'Cuentas por rol', child: roles);
              return dos
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: a),
                        const SizedBox(width: Space.l),
                        Expanded(child: b),
                      ],
                    )
                  : Column(
                      children: [
                        a,
                        const SizedBox(height: Space.l),
                        b,
                      ],
                    );
            },
          ),
        ),
        const SizedBox(height: Space.xl),
        r(
          SectionLabel(
            'Tiendas por verificar',
            trailing: Text(
              '${pendientes.length}',
              style: t.mono(12, 600).copyWith(color: p.accent),
            ),
          ),
        ),
        if (pendientes.isEmpty)
          r(
            Text(
              'Todas las tiendas están verificadas.',
              style: t.secondary(14),
            ),
          )
        else
          for (final punto in pendientes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(punto.nombre, style: t.body(15, 650)),
                    Text(
                      '${punto.zona} · ${punto.tipoInsumo} · ${punto.direccion} · Tel. ${punto.telefono}',
                      style: t.secondary(12.5),
                    ),
                    if (punto.propietarioId != null)
                      Text(
                        'Registrada por su negocio',
                        style: t.mono(12).copyWith(color: p.accent),
                      ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        AppButton(
                          label: 'Verificar',
                          icon: Icons.verified_outlined,
                          expand: false,
                          onPressed: () => _verificar(punto, true),
                        ),
                        AppButton(
                          label: 'Ver ficha',
                          icon: Icons.open_in_new_rounded,
                          secondary: true,
                          expand: false,
                          onPressed: () => shell?.abrirDetalle(punto),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: Space.xl),
        r(const SectionLabel('Herramientas')),
        r(
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              AppButton(
                label: 'Exportar catálogo (CSV)',
                icon: Icons.download_rounded,
                expand: false,
                onPressed: _exportar,
              ),
              AppButton(
                label: 'Gestionar puntos, reseñas y cuentas',
                icon: Icons.admin_panel_settings_outlined,
                secondary: true,
                expand: false,
                onPressed: () => shell?.irA('Gestión'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Indicadores extends StatelessWidget {
  const _Indicadores({required this.datos});
  final List<(String, String, IconData)> datos;
  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 560 ? 4 : 2;
        final w = (c.maxWidth - 10 * (cols - 1)) / cols;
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
                        style: t.number(30).copyWith(color: p.textPrimary),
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
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.titulo, required this.child});
  final String titulo;
  final Widget child;
  @override
  Widget build(BuildContext context) => SurfaceCard(
    padding: const EdgeInsets.all(Space.l + 2),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(titulo, style: context.type.body(16, 700)),
        const SizedBox(height: Space.m),
        child,
      ],
    ),
  );
}

/// Barras apiladas por zona con los tres estados (colores de estado, con
/// leyenda y conteos en texto para no depender solo del color).
class _EstadoPorZona extends StatelessWidget {
  const _EstadoPorZona({required this.puntos});
  final List<PuntoDistribucion> puntos;
  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    final lista = zonas.skip(1).toList();
    final maximo = lista.fold<int>(
      1,
      (m, z) => puntos.where((x) => x.zona == z).length > m
          ? puntos.where((x) => x.zona == z).length
          : m,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            for (final e in estados)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(iconoEstado(e), size: 14, color: p.estado(e)),
                  const SizedBox(width: 4),
                  Text(etiquetaEstado(e), style: t.secondary(12.5)),
                ],
              ),
          ],
        ),
        const SizedBox(height: 12),
        for (final z in lista) ...[
          Builder(
            builder: (context) {
              final deZona = puntos.where((x) => x.zona == z).toList();
              final cuenta = {
                for (final e in estados)
                  e: deZona.where((x) => x.estado == e).length,
              };
              return Semantics(
                label:
                    '$z: ${estados.map((e) => '${cuenta[e]} ${etiquetaEstado(e)}').join(', ')}',
                excludeSemantics: true,
                child: Row(
                  children: [
                    SizedBox(
                      width: 92,
                      child: Text(
                        z,
                        style: t.body(13, 600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final ancho = c.maxWidth * deZona.length / maximo;
                          final total = deZona.isEmpty ? 1 : deZona.length;
                          return Row(
                            children: [
                              SizedBox(
                                width: ancho,
                                height: 16,
                                child: Row(
                                  children: [
                                    for (final e in estados)
                                      if (cuenta[e]! > 0)
                                        Expanded(
                                          flex: cuenta[e]! * 100 ~/ total,
                                          child: Tooltip(
                                            message:
                                                '$z · ${etiquetaEstado(e)}: ${cuenta[e]}',
                                            child: Container(
                                              margin: const EdgeInsets.only(
                                                right: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: p.estado(e),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                            ),
                                          ),
                                        ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 24,
                      child: Text(
                        '${deZona.length}',
                        textAlign: TextAlign.right,
                        style: t.mono(12, 600),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Columnas por día (una sola serie, en el color de acento).
class _Actividad extends StatelessWidget {
  const _Actividad({required this.fechas});
  final List<DateTime> fechas;
  static const _dias = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    final hoy = DateUtils.dateOnly(DateTime.now());
    final dias = [for (var k = 6; k >= 0; k--) hoy.subtract(Duration(days: k))];
    final cuenta = [
      for (final d in dias)
        fechas.where((f) => DateUtils.isSameDay(f, d)).length,
    ];
    final maximo = cuenta.fold<int>(1, (m, c) => c > m ? c : m);
    final total = cuenta.fold<int>(0, (s, c) => s + c);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$total reportes, reseñas y quejas esta semana',
          style: t.secondary(13),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 130,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var k = 0; k < 7; k++)
                Expanded(
                  child: Tooltip(
                    message:
                        '${_dias[dias[k].weekday - 1]} ${dias[k].day}: ${cuenta[k]}',
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (cuenta[k] == maximo && cuenta[k] > 0 || k == 6)
                          Text('${cuenta[k]}', style: t.mono(11.5, 600)),
                        const SizedBox(height: 4),
                        TweenAnimationBuilder<double>(
                          tween: Tween(end: cuenta[k] / maximo),
                          duration: motion(context, AppMotion.slow),
                          curve: Curves.easeOutCubic,
                          builder: (context, v, _) => Container(
                            height: 2 + 92 * v,
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                              color: k == 6
                                  ? p.accent
                                  : p.accent.withValues(alpha: .55),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        Container(height: 1, color: p.border),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var k = 0; k < 7; k++)
              Expanded(
                child: Text(
                  k == 6 ? 'hoy' : _dias[dias[k].weekday - 1],
                  textAlign: TextAlign.center,
                  style: t.secondary(11.5),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _QuejasPorMotivo extends StatelessWidget {
  const _QuejasPorMotivo({required this.quejas});
  final List<Queja> quejas;
  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final cuenta = <String, int>{};
    for (final q in quejas) {
      cuenta[q.motivo] = (cuenta[q.motivo] ?? 0) + 1;
    }
    final orden = cuenta.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (orden.isEmpty) return Text('No hay quejas.', style: t.secondary(14));
    final maximo = orden.first.value;
    return Column(
      children: [
        for (final (k, e) in orden.indexed) ...[
          RankingBar(label: e.key, value: e.value, max: maximo, index: k),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _UsuariosPorRol extends StatelessWidget {
  const _UsuariosPorRol({required this.usuarios, required this.comunidad});
  final List<Usuario>? usuarios;
  final bool comunidad;
  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    if (comunidad) {
      return Text(
        'En Comunidad las cuentas viven en el servidor.',
        style: t.secondary(14),
      );
    }
    final lista = usuarios;
    if (lista == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final iconos = {
      Rol.ciudadano: Icons.shopping_bag_outlined,
      Rol.negocio: Icons.storefront_outlined,
      Rol.administrador: Icons.admin_panel_settings_outlined,
    };
    return Column(
      children: [
        for (final rol in Rol.todos)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Icon(iconos[rol], color: p.accent, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(Rol.etiqueta(rol), style: t.body(14))),
                Text(
                  '${lista.where((u) => u.rol == rol).length}',
                  style: t.number(22).copyWith(color: p.textPrimary),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
