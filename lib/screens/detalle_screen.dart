import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/demo_data.dart';
import '../main.dart';
import '../models/punto_distribucion.dart';
import '../services/cloudinary_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bodega/mini_bodega.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/map_view.dart';
import '../widgets/common/point_card.dart';
import '../widgets/common/ranking_bar.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/status_pill.dart';
import '../widgets/effects/micro.dart';
import '../widgets/effects/split_text.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'opiniones.dart';
import 'punto_form_screen.dart';
import 'reportar_screen.dart';
import 'requiere_cuenta.dart';

/// Detalle de un punto: estado, mapa, disponibilidad reportada, historial,
/// horario y contacto.
class DetalleScreen extends StatelessWidget {
  const DetalleScreen({super.key, required this.punto});
  final PuntoDistribucion punto;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    // El punto puede haberse actualizado en el estado global.
    final actual =
        state.puntos.where((x) => x.id == punto.id).firstOrNull ?? punto;
    final reportes = state.reportesDe(actual.id!);
    final favorita = state.favoritas.contains(actual.zona);
    final propio = state.puedeGestionar(actual);
    final conteo = {
      for (final e in estados) e: reportes.where((r) => r.estado == e).length,
    };
    final totalReportes = reportes.length;
    var i = 0;
    Widget r(Widget w) => Reveal(index: i++, child: w);

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    Space.screen,
                    Space.s,
                    Space.screen,
                    Space.xl,
                  ),
                  children: [
                    MaxWidth(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ScreenHeader(
                            title: actual.nombre,
                            step: 3,
                            leading: IconButton(
                              tooltip: 'Volver',
                              onPressed: () => Navigator.maybePop(context),
                              icon: const Icon(Icons.arrow_back_rounded),
                            ),
                            trailing: propio
                                ? _MenuPropietario(punto: actual)
                                : null,
                            titleWidget: Hero(
                              tag: 'punto-${actual.id}',
                              flightShuttleBuilder: heroShuttle,
                              child: Material(
                                type: MaterialType.transparency,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.caps(
                                        '${actual.zona} · ${actual.tipoInsumo}',
                                      ),
                                      style: t.label(color: p.accent),
                                    ),
                                    const SizedBox(height: 8),
                                    Semantics(
                                      header: true,
                                      child: SplitText(
                                        actual.nombre,
                                        style: t.display(32),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            subtitle: Text(
                              actual.direccion,
                              style: t.secondary(15),
                            ),
                          ),
                          const SizedBox(height: Space.xl),
                          r(
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                StatusPill(
                                  actual.estado,
                                  large: true,
                                  fresh: datoReciente(actual),
                                ),
                                Text(
                                  'Actualizado ${haceCuanto(actual.fechaActualizacion)}',
                                  style: t.mono(13, 600),
                                ),
                                if (actual.verificado)
                                  Tooltip(
                                    message: 'La administración comprobó que este punto es real',
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.verified_rounded,
                                          size: 18,
                                          color: p.success,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          t.caps('verificado'),
                                          style: t.label(color: p.success),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: Space.xl),
                          r(MiniBodega(punto: actual)),
                          const SizedBox(height: Space.xl),
                          r(MiniMap(punto: actual)),
                          const SizedBox(height: Space.xl),
                          r(
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _Dato(
                                    etiqueta: 'Precio',
                                    valor: precioBs(actual.precio),
                                    detalle: 'referencial',
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _Dato(
                                    etiqueta: 'Horario',
                                    valor: actual.horario,
                                    detalle: 'lunes a sábado',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          r(
                            _Dato(
                              etiqueta: 'Contacto',
                              valor: actual.telefono,
                              detalle: 'Toca para copiar',
                              onTap: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: actual.telefono),
                                );
                                if (context.mounted) {
                                  mostrarMensaje(context, 'Teléfono copiado');
                                }
                              },
                              icon: Icons.copy_rounded,
                            ),
                          ),
                          const SizedBox(height: 12),
                          r(
                            AppButton(
                              label: 'Llamar a la tienda',
                              icon: Icons.call_outlined,
                              secondary: true,
                              onPressed: () => llamar(context, actual.telefono),
                            ),
                          ),
                          const SizedBox(height: Space.xxl),
                          r(
                            SectionLabel(
                              'Disponibilidad reportada',
                              trailing: Text(
                                '$totalReportes reportes',
                                style: t.mono(12),
                              ),
                            ),
                          ),
                          if (totalReportes == 0)
                            r(
                              Text(
                                'Aún no hay reportes de este punto. Sé el primero en contar cómo está.',
                                style: t.secondary(14),
                              ),
                            )
                          else
                            for (final (k, e) in estados.indexed) ...[
                              r(
                                Discarded(
                                  discarded: conteo[e] == 0,
                                  child: RankingBar(
                                    label: etiquetaEstado(e),
                                    value: (conteo[e]! * 100 / totalReportes)
                                        .round(),
                                    max: 100,
                                    suffix: ' %',
                                    color: p.estado(e),
                                    index: k,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                          if (reportes.isNotEmpty) ...[
                            const SizedBox(height: Space.xl),
                            r(const SectionLabel('Reportes recientes')),
                            for (final rep in reportes.take(5))
                              r(
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _Cita(
                                    texto: _textoReporte(
                                      rep.estado,
                                      rep.detalles,
                                      rep.comentario,
                                    ),
                                    pie:
                                        '${rep.autor.isEmpty ? 'Vecino' : rep.autor} · ${haceCuanto(rep.fecha)}',
                                    color: p.estado(rep.estado),
                                    foto: rep.foto,
                                  ),
                                ),
                              ),
                          ],
                          const SizedBox(height: Space.xxl),
                          r(OpinionesSeccion(punto: actual)),
                          if (!state.repo.persistente) ...[
                            const SizedBox(height: Space.l),
                            Text(
                              'Vista previa: los cambios no se guardan al cerrar.',
                              style: t.secondary(12),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _BarraAcciones(punto: actual, favorita: favorita),
            ],
          ),
        ),
      ),
    );
  }

  static String _textoReporte(
    String estado,
    List<String> detalles,
    String comentario,
  ) {
    if (comentario.isNotEmpty) return comentario;
    final base = switch (estado) {
      'Disponible' => 'Hay stock',
      'Poco stock' => 'Quedan pocos',
      _ => 'Ya no hay',
    };
    return detalles.isEmpty ? base : '$base. ${detalles.join(', ')}.';
  }
}

class _BarraAcciones extends StatelessWidget {
  const _BarraAcciones({required this.punto, required this.favorita});
  final PuntoDistribucion punto;
  final bool favorita;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final state = AppScope.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.background,
        border: Border(top: BorderSide(color: p.border)),
      ),
      padding: const EdgeInsets.fromLTRB(
        Space.screen,
        Space.m,
        Space.screen,
        Space.m,
      ),
      child: MaxWidth(
        child: Row(
          children: [
            Container(
              width: 56,
              height: 52,
              decoration: BoxDecoration(
                border: Border.all(color: p.border),
                borderRadius: BorderRadius.circular(Space.rButton),
              ),
              child: Center(
                child: FavoriteButton(
                  active: favorita,
                  zona: punto.zona,
                  onPressed: () async {
                    if (!await exigirCuenta(context, 'guardar zonas')) return;
                    try {
                      await state.toggleFavorita(punto.zona);
                      if (context.mounted) {
                        mostrarMensaje(
                          context,
                          favorita
                              ? '${punto.zona} quitada de tus zonas'
                              : '${punto.zona} guardada para ver sin conexión',
                        );
                      }
                    } catch (_) {
                      if (context.mounted) {
                        mostrarMensaje(context, 'No se pudo guardar la zona.');
                      }
                    }
                  },
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                label: 'Reportar estado',
                icon: Icons.campaign_outlined,
                onPressed: () async {
                  if (!await exigirCuenta(context, 'reportar el estado')) {
                    return;
                  }
                  if (!context.mounted) return;
                  await Navigator.push(
                    context,
                    appRoute(context, ReportarScreen(punto: punto)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuPropietario extends StatelessWidget {
  const _MenuPropietario({required this.punto});
  final PuntoDistribucion punto;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    return PopupMenuButton<String>(
      tooltip: 'Opciones del punto',
      icon: const Icon(Icons.more_horiz_rounded),
      onSelected: (v) async {
        if (v == 'editar') {
          final saved = await Navigator.push<PuntoDistribucion>(
            context,
            appRoute(context, PuntoFormScreen(punto: punto)),
          );
          if (saved != null && context.mounted) {
            mostrarMensaje(context, 'Punto actualizado');
          }
          return;
        }
        final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('¿Retirar este punto?'),
            content: const Text(
              'Dejará de verse en el catálogo. Los reportes anteriores se conservan.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Retirar'),
              ),
            ],
          ),
        );
        if (ok == true && context.mounted) {
          try {
            await state.eliminarPunto(punto);
            if (context.mounted) Navigator.pop(context);
          } catch (e) {
            if (context.mounted) mostrarMensaje(context, '$e');
          }
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'editar', child: Text('Editar datos')),
        PopupMenuItem(value: 'retirar', child: Text('Retirar punto')),
      ],
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({
    required this.etiqueta,
    required this.valor,
    this.detalle,
    this.onTap,
    this.icon,
  });
  final String etiqueta, valor;
  final String? detalle;
  final VoidCallback? onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Semantics(
      button: onTap != null,
      label: '$etiqueta: $valor',
      excludeSemantics: true,
      child: SurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.all(Space.l),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.caps(etiqueta), style: t.label()),
                  const SizedBox(height: 6),
                  Text(valor, style: t.body(16, 650)),
                  if (detalle != null) Text(detalle!, style: t.secondary(12)),
                ],
              ),
            ),
            if (icon != null) Icon(icon, size: 18, color: p.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _Cita extends StatelessWidget {
  const _Cita({
    required this.texto,
    required this.pie,
    required this.color,
    this.foto = '',
  });
  final String texto, pie;
  final Color color;

  /// Foto de evidencia del reporte (URL de Cloudinary), si la hay.
  final String foto;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Container(
      padding: const EdgeInsets.all(Space.l),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(Space.rCard),
        border: Border(left: BorderSide(color: color, width: 3)),
        boxShadow: p.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('«$texto»', style: t.quote()),
          if (foto.isNotEmpty) ...[
            const SizedBox(height: 10),
            _FotoReporte(url: foto),
          ],
          const SizedBox(height: 8),
          Text(t.caps(pie), style: t.label()),
        ],
      ),
    );
  }
}

/// Miniatura de la foto de un reporte; al tocarla se ve completa.
class _FotoReporte extends StatelessWidget {
  const _FotoReporte({required this.url});
  final String url;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Ver la foto del reporte',
      child: GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => Dialog(
            clipBehavior: Clip.antiAlias,
            child: InteractiveViewer(
              child: Image.network(
                CloudinaryService.miniatura(url, ancho: 1400),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Padding(
                  padding: EdgeInsets.all(Space.xl),
                  child: Text('No se pudo cargar la foto.'),
                ),
              ),
            ),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            CloudinaryService.miniatura(url),
            height: 160,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

/// Abre el marcador del teléfono. Si el dispositivo no puede llamar (por
/// ejemplo, un navegador de escritorio), copia el número.
Future<void> llamar(BuildContext context, String telefono) async {
  final numero = telefono.replaceAll(RegExp(r'[^\d+]'), '');
  var ok = false;
  try {
    ok = await launchUrl(Uri(scheme: 'tel', path: numero));
  } catch (_) {
    ok = false;
  }
  if (!ok) {
    await Clipboard.setData(ClipboardData(text: telefono));
    if (context.mounted) {
      mostrarMensaje(
        context,
        'No se pudo abrir el teléfono aquí. Copiamos el número: $telefono',
      );
    }
  }
}
