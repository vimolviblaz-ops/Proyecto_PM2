import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/comunidad.dart';
import '../models/punto_distribucion.dart';
import '../services/sonido.dart';
import '../theme/app_theme.dart';
import '../widgets/effects/micro.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'detalle_screen.dart';

IconData iconoAviso(String tipo) => switch (tipo) {
  'queja' => Icons.report_problem_outlined,
  'respuesta' => Icons.mark_chat_read_outlined,
  'acuse' => Icons.inbox_outlined,
  'resena' => Icons.star_outline_rounded,
  'zona' => Icons.location_on_outlined,
  'bienvenida' => Icons.waving_hand_outlined,
  _ => Icons.notifications_none_rounded,
};

String haceAviso(DateTime f) => haceCuanto(f);

/// Escucha los avisos nuevos de [AppState]: suena y desliza una tarjeta
/// desde la derecha, encima de cualquier pantalla.
class AvisosHost extends StatefulWidget {
  const AvisosHost({
    super.key,
    required this.child,
    required this.navigatorKey,
    required this.sonido,
  });
  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;
  final Sonido sonido;
  @override
  State<AvisosHost> createState() => _AvisosHostState();
}

class _AvisosHostState extends State<AvisosHost> {
  StreamSubscription<Notificacion>? _sub;
  Notificacion? _actual;
  Timer? _ocultar;
  int _serie = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sub ??= AppScope.read(context).avisos.listen(_mostrar);
  }

  void _mostrar(Notificacion n) {
    final state = AppScope.read(context);
    if (state.sonido) unawaited(widget.sonido.notificar());
    _ocultar?.cancel();
    setState(() {
      _actual = n;
      _serie++;
    });
    _ocultar = Timer(const Duration(seconds: 5), _cerrar);
  }

  void _cerrar() {
    if (mounted) setState(() => _actual = null);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ocultar?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final n = _actual;
    return Stack(
      children: [
        widget.child,
        Positioned(
          top: MediaQuery.paddingOf(context).top + 12,
          right: 12,
          width: (ancho - 24).clamp(0, 380).toDouble(),
          child: AnimatedSwitcher(
            duration: motion(context, AppMotion.normal),
            switchInCurve: AppMotion.out,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, a) => SlideTransition(
              position: Tween(
                begin: const Offset(1.15, 0),
                end: Offset.zero,
              ).animate(a),
              child: FadeTransition(opacity: a, child: child),
            ),
            child: n == null
                ? const SizedBox.shrink(key: ValueKey('vacio'))
                : _Toast(
                    key: ValueKey(_serie),
                    aviso: n,
                    onCerrar: _cerrar,
                    onAbrir: () {
                      _cerrar();
                      final ctx = widget.navigatorKey.currentContext;
                      if (ctx != null) mostrarAvisos(ctx);
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _Toast extends StatelessWidget {
  const _Toast({
    super.key,
    required this.aviso,
    required this.onCerrar,
    required this.onAbrir,
  });
  final Notificacion aviso;
  final VoidCallback onCerrar, onAbrir;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Semantics(
      liveRegion: true,
      label: 'Aviso: ${aviso.titulo}. ${aviso.cuerpo}',
      child: Material(
        color: p.surface,
        elevation: 0,
        borderRadius: BorderRadius.circular(Space.rCard),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Space.rCard),
            border: Border.all(color: p.accent, width: 1.5),
            boxShadow: p.cardShadow,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(Space.rCard),
            onTap: onAbrir,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PopIn(
                    delay: const Duration(milliseconds: 120),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: p.accent,
                      child: Icon(
                        iconoAviso(aviso.tipo),
                        size: 18,
                        color: p.onAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          aviso.titulo,
                          style: t.body(14.5, 650),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          aviso.cuerpo,
                          style: t.secondary(13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Sin tooltip: el aviso vive fuera del Navigator (sin Overlay).
                  Semantics(
                    button: true,
                    label: 'Cerrar aviso',
                    excludeSemantics: true,
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: onCerrar,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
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

/// Campana con el número de avisos sin leer. Abre el panel derecho.
class CampanaAvisos extends StatelessWidget {
  const CampanaAvisos({super.key});
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (state.usuario == null) return const SizedBox.shrink();
    final p = context.palette;
    final n = state.noLeidas;
    return Semantics(
      button: true,
      label: n == 0 ? 'Avisos' : 'Avisos, $n sin leer',
      excludeSemantics: true,
      child: IconButton(
        tooltip: 'Avisos',
        onPressed: () => mostrarAvisos(context),
        icon: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.notifications_none_rounded, size: 26),
            if (n > 0)
              Positioned(
                right: -6,
                top: -4,
                child: PopIn(
                  trigger: n,
                  initial: false,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    constraints: const BoxConstraints(minWidth: 18),
                    decoration: BoxDecoration(
                      color: p.accent,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: p.background, width: 1.5),
                    ),
                    child: Text(
                      n > 99 ? '99+' : '$n',
                      textAlign: TextAlign.center,
                      style: context.type
                          .mono(10.5, 700)
                          .copyWith(color: p.onAccent),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Panel de avisos que entra desde la derecha.
Future<void> mostrarAvisos(BuildContext context) {
  final state = AppScope.read(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar avisos',
    barrierColor: Colors.black38,
    transitionDuration: motion(context, AppMotion.normal),
    pageBuilder: (c, _, _) => const _PanelAvisos(),
    transitionBuilder: (c, a, _, child) => SlideTransition(
      position: Tween(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: a, curve: AppMotion.out)),
      child: child,
    ),
  ).whenComplete(state.marcarLeidas);
}

class _PanelAvisos extends StatelessWidget {
  const _PanelAvisos();
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final lista = state.misNotificaciones;
    final ancho = MediaQuery.sizeOf(context).width;
    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: p.background,
        child: SizedBox(
          width: ancho < 440 ? ancho * .92 : 400,
          height: double.infinity,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Avisos', style: t.display(28)),
                            Text(
                              state.noLeidas == 0
                                  ? 'Estás al día'
                                  : '${state.noLeidas} sin leer',
                              style: t.secondary(13),
                            ),
                          ],
                        ),
                      ),
                      Tooltip(
                        message: state.sonido
                            ? 'Silenciar avisos'
                            : 'Activar sonido',
                        child: IconButton(
                          onPressed: () => state.cambiarSonido(!state.sonido),
                          icon: Icon(
                            state.sonido
                                ? Icons.volume_up_outlined
                                : Icons.volume_off_outlined,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cerrar',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Divider(color: p.border),
                Expanded(
                  child: lista.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              'Aquí llegan las respuestas a tus quejas y los cambios en tus zonas.',
                              textAlign: TextAlign.center,
                              style: t.secondary(14),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                          itemCount: lista.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (c, i) {
                            final n = lista[i];
                            final nueva = state.esNoLeida(n);
                            return Reveal(
                              index: i.clamp(0, 8),
                              child: Material(
                                color: nueva
                                    ? p.accent.withValues(alpha: .08)
                                    : p.surface,
                                borderRadius: BorderRadius.circular(Space.rRow),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(
                                    Space.rRow,
                                  ),
                                  onTap: n.puntoId == null
                                      ? null
                                      : () => _abrirPunto(c, n.puntoId!),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          iconoAviso(n.tipo),
                                          color: p.accent,
                                          size: 22,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                n.titulo,
                                                style: t.body(14.5, 650),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                n.cuerpo,
                                                style: t.secondary(13),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                haceAviso(n.fecha),
                                                style: t.mono(11),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (nueva)
                                          Container(
                                            width: 8,
                                            height: 8,
                                            margin: const EdgeInsets.only(
                                              top: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: p.accent,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _abrirPunto(BuildContext context, int id) {
    final punto = AppScope.read(context).puntos
        .where((p) => p.id == id)
        .firstOrNull;
    final nav = Navigator.of(context);
    nav.pop();
    if (punto != null) {
      nav.push(appRoute(context, DetalleScreen(punto: punto)));
    }
  }
}
