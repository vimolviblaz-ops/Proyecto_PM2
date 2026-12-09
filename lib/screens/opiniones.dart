import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/comunidad.dart';
import '../models/punto_distribucion.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/pill_chip.dart';
import '../widgets/effects/micro.dart';
import 'requiere_cuenta.dart';

/// Estrellas de solo lectura (admite medias).
class Estrellas extends StatelessWidget {
  const Estrellas(this.valor, {super.key, this.size = 16});
  final double valor;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = context.palette.warning;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            valor >= i
                ? Icons.star_rounded
                : valor >= i - .5
                ? Icons.star_half_rounded
                : Icons.star_outline_rounded,
            size: size,
            color: c,
          ),
      ],
    );
  }
}

/// Bloque del detalle: promedio, últimas reseñas y botones para opinar o
/// quejarse.
class OpinionesSeccion extends StatelessWidget {
  const OpinionesSeccion({super.key, required this.punto});
  final PuntoDistribucion punto;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.type;
    final p = context.palette;
    final lista = state.resenasDe(punto.id!);
    final promedio = state.promedioDe(punto.id!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          'Opiniones de vecinos',
          trailing: Text('${lista.length} reseñas', style: t.mono(12)),
        ),
        if (promedio != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Text(
                  promedio.toStringAsFixed(1),
                  style: t.number(40).copyWith(color: p.textPrimary),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Estrellas(promedio, size: 20),
                    Text('de 5 estrellas', style: t.secondary(12.5)),
                  ],
                ),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Nadie opinó todavía sobre este punto.',
              style: t.secondary(14),
            ),
          ),
        for (final r in lista.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SurfaceCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Estrellas(r.estrellas.toDouble(), size: 15),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${r.autor} · ${haceCuanto(r.fecha)}',
                          style: t.mono(11.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (r.comentario.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(r.comentario, style: t.body(14)),
                  ],
                  if (r.respondida) RespuestaTienda(r.respuesta),
                ],
              ),
            ),
          ),
        const SizedBox(height: 4),
        if (state.esMiTienda(punto.id))
          Text(
            'Es tu tienda: responde a tus clientes desde la pestaña «Clientes».',
            style: t.secondary(14),
          )
        else if (state.esNegocio)
          Text(
            'Las cuentas de negocio no califican otras tiendas: así las estrellas son solo de compradores.',
            style: t.secondary(14),
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              AppButton(
                label: 'Escribir reseña',
                icon: Icons.rate_review_outlined,
                secondary: true,
                expand: false,
                onPressed: () async {
                  if (await exigirCuenta(context, 'dejar una reseña') &&
                      context.mounted) {
                    await mostrarFormResena(context, punto);
                  }
                },
              ),
              AppButton(
                label: 'Hacer una queja',
                icon: Icons.report_gmailerrorred_outlined,
                secondary: true,
                expand: false,
                onPressed: () async {
                  if (await exigirCuenta(context, 'presentar una queja') &&
                      context.mounted) {
                    await mostrarFormQueja(context, punto);
                  }
                },
              ),
            ],
          ),
      ],
    );
  }
}

/// Respuesta pública del negocio debajo de una reseña.
class RespuestaTienda extends StatelessWidget {
  const RespuestaTienda(this.texto, {super.key});
  final String texto;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: p.accent.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(10),
        border: Border(left: BorderSide(color: p.accent, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.caps('Respuesta de la tienda'),
            style: t.label(color: p.accent),
          ),
          const SizedBox(height: 2),
          Text(texto, style: t.body(14)),
        ],
      ),
    );
  }
}

Future<void> _hoja(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
          child: child,
        ),
      ),
    );

Future<void> mostrarFormResena(BuildContext context, PuntoDistribucion p) =>
    _hoja(context, _FormResena(punto: p));

Future<void> mostrarFormQueja(BuildContext context, PuntoDistribucion p) =>
    _hoja(context, _FormQueja(punto: p));

class _FormResena extends StatefulWidget {
  const _FormResena({required this.punto});
  final PuntoDistribucion punto;
  @override
  State<_FormResena> createState() => _FormResenaState();
}

class _FormResenaState extends State<_FormResena> {
  int _estrellas = 0;
  final _texto = TextEditingController();
  final _shake = ShakeController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_estrellas == 0) {
      setState(() => _error = 'Elige de 1 a 5 estrellas.');
      _shake.shake();
      return;
    }
    if (_texto.text.trim().length > 300) {
      setState(() => _error = 'El comentario admite hasta 300 caracteres.');
      _shake.shake();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = AppScope.read(context);
    final nav = Navigator.of(context);
    final mensaje = ScaffoldMessenger.of(context);
    try {
      await state.resenar(widget.punto, _estrellas, _texto.text);
      nav.pop();
      mensaje.showSnackBar(
        const SnackBar(content: Text('¡Gracias! Tu reseña ya se ve.')),
      );
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    const textos = ['', 'Muy malo', 'Malo', 'Regular', 'Bueno', 'Excelente'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('¿Cómo te fue en ${widget.punto.nombre}?', style: t.display(24)),
        const SizedBox(height: 16),
        Shake(
          controller: _shake,
          child: Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Semantics(
                  button: true,
                  selected: _estrellas == i,
                  label: '$i estrellas',
                  excludeSemantics: true,
                  child: IconButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() => _estrellas = i),
                    icon: AnimatedScale(
                      scale: _estrellas >= i ? 1.15 : 1,
                      duration: motion(context, AppMotion.fast),
                      curve: Curves.easeOutBack,
                      child: Icon(
                        _estrellas >= i
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 36,
                        color: p.warning,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Text(
          _estrellas == 0 ? 'Toca las estrellas' : textos[_estrellas],
          style: t.mono(13, 600).copyWith(color: p.accent),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _texto,
          enabled: !_busy,
          maxLength: 300,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Comentario (opcional)',
            hintText: 'Atención, precios, rapidez…',
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: t.body(14).copyWith(color: p.accentStrong),
              ),
            ),
          ),
        const SizedBox(height: 8),
        AppButton(
          label: 'Publicar reseña',
          icon: Icons.send_rounded,
          busy: _busy,
          onPressed: _enviar,
        ),
      ],
    );
  }
}

class _FormQueja extends StatefulWidget {
  const _FormQueja({required this.punto});
  final PuntoDistribucion punto;
  @override
  State<_FormQueja> createState() => _FormQuejaState();
}

class _FormQuejaState extends State<_FormQueja> {
  String? _motivo;
  final _texto = TextEditingController();
  final _shake = ShakeController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final detalle = _texto.text.trim();
    final error = _motivo == null
        ? 'Elige el motivo de la queja.'
        : detalle.length < 10
        ? 'Cuenta qué pasó en al menos 10 caracteres.'
        : detalle.length > 500
        ? 'La queja admite hasta 500 caracteres.'
        : null;
    if (error != null) {
      setState(() => _error = error);
      _shake.shake();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = AppScope.read(context);
    final nav = Navigator.of(context);
    try {
      await state.quejar(widget.punto, _motivo!, detalle);
      nav.pop();
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Queja sobre ${widget.punto.nombre}', style: t.display(24)),
        const SizedBox(height: 6),
        Text(
          'La recibe la administración y te responde por la campana de avisos.',
          style: t.secondary(14),
        ),
        const SizedBox(height: 16),
        Text(t.caps('Motivo'), style: t.label()),
        const SizedBox(height: 8),
        Shake(
          controller: _shake,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in motivosQueja)
                PillChip(
                  label: m,
                  selected: _motivo == m,
                  onTap: _busy ? null : () => setState(() => _motivo = m),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _texto,
          enabled: !_busy,
          maxLength: 500,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: '¿Qué pasó?',
            hintText: 'Cuándo fue, qué viste, precio cobrado…',
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: t.body(14).copyWith(color: p.accentStrong),
              ),
            ),
          ),
        const SizedBox(height: 8),
        AppButton(
          label: 'Enviar queja',
          icon: Icons.send_rounded,
          busy: _busy,
          onPressed: _enviar,
        ),
      ],
    );
  }
}

/// Lista de quejas con respuesta: todas para el administrador, o solo las
/// de una tienda ([puntoId]) para su negocio.
class QuejasAdmin extends StatelessWidget {
  const QuejasAdmin({super.key, this.puntoId});
  final int? puntoId;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.type;
    final p = context.palette;
    final lista = puntoId == null ? state.quejas : state.quejasDe(puntoId!);
    if (lista.isEmpty) {
      return Text(
        puntoId == null ? 'No hay quejas.' : 'Ningún cliente se quejó. ¡Bien!',
        style: t.secondary(14),
      );
    }
    final abiertas = lista.where((q) => !q.respondida).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.caps('$abiertas por responder · ${lista.length} en total'),
          style: t.label(color: p.accent),
        ),
        const SizedBox(height: 8),
        for (final q in lista)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SurfaceCard(
              borderColor: q.respondida ? null : p.accent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'N.º ${q.id} · ${q.motivo}',
                          style: t.body(15, 650),
                        ),
                      ),
                      Text(
                        t.caps(q.respondida ? 'respondida' : 'abierta'),
                        style: t.label(
                          color: q.respondida ? p.success : p.accentStrong,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${q.nombrePunto} · ${q.autor} · ${haceCuanto(q.fecha)}',
                    style: t.secondary(12.5),
                  ),
                  const SizedBox(height: 6),
                  Text(q.detalle, style: t.body(14)),
                  if (q.respondida) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Respuesta: ${q.respuesta}',
                      style: t.body(14).copyWith(color: p.accent),
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    AppButton(
                      label: 'Responder',
                      icon: Icons.reply_rounded,
                      secondary: true,
                      expand: false,
                      onPressed: () => _hoja(
                        context,
                        _FormRespuesta(
                          titulo: 'Responder queja N.º ${q.id}',
                          detalle: q.detalle,
                          para: q.autor,
                          enviar: (texto) => state.responderQueja(q, texto),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _FormRespuesta extends StatefulWidget {
  const _FormRespuesta({
    required this.titulo,
    required this.detalle,
    required this.para,
    required this.enviar,
  });
  final String titulo, detalle, para;
  final Future<void> Function(String) enviar;
  @override
  State<_FormRespuesta> createState() => _FormRespuestaState();
}

class _FormRespuestaState extends State<_FormRespuesta> {
  final _texto = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_texto.text.trim().length < 5) {
      setState(
        () => _error = 'Escribe una respuesta de al menos 5 caracteres.',
      );
      return;
    }
    setState(() => _busy = true);
    final nav = Navigator.of(context);
    try {
      await widget.enviar(_texto.text);
      nav.pop();
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.titulo, style: t.display(24)),
        const SizedBox(height: 6),
        Text(widget.detalle, style: t.secondary(14)),
        const SizedBox(height: 16),
        TextField(
          controller: _texto,
          enabled: !_busy,
          maxLength: 500,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: 'Respuesta para ${widget.para}',
            errorText: _error,
          ),
        ),
        const SizedBox(height: 8),
        AppButton(
          label: 'Enviar respuesta',
          icon: Icons.send_rounded,
          busy: _busy,
          onPressed: _enviar,
        ),
      ],
    );
  }
}

/// Reseñas para responder (negocio, solo su tienda) o moderar
/// (administración, todas, con opción de ocultar las ofensivas o falsas).
class ResenasGestion extends StatelessWidget {
  const ResenasGestion({super.key, this.puntoId});
  final int? puntoId;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.type;
    final p = context.palette;
    final moderar = state.esAdmin;
    final lista = puntoId == null
        ? state.resenas
        : state.resenasDe(puntoId!, conOcultas: moderar);
    if (lista.isEmpty) {
      return Text('Todavía no hay reseñas.', style: t.secondary(14));
    }
    final nombres = {for (final x in state.puntos) x.id: x.nombre};
    final sinResponder = lista.where((r) => !r.respondida && !r.oculta).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.caps(
            moderar
                ? '${lista.where((r) => r.oculta).length} ocultas · ${lista.length} en total'
                : '$sinResponder sin responder · ${lista.length} en total',
          ),
          style: t.label(color: p.accent),
        ),
        const SizedBox(height: 8),
        for (final r in lista)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Opacity(
              opacity: r.oculta ? .55 : 1,
              child: SurfaceCard(
                borderColor: !r.respondida && !r.oculta && !moderar
                    ? p.accent
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Estrellas(r.estrellas.toDouble(), size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${r.autor} · ${haceCuanto(r.fecha)}',
                            style: t.mono(11.5),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (r.oculta)
                          Text(
                            t.caps('oculta'),
                            style: t.label(color: p.accentStrong),
                          ),
                      ],
                    ),
                    if (puntoId == null)
                      Text(
                        nombres[r.puntoId] ?? 'Punto ${r.puntoId}',
                        style: t.body(14, 650),
                      ),
                    if (r.comentario.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(r.comentario, style: t.body(14)),
                    ],
                    if (r.respondida) RespuestaTienda(r.respuesta),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (!r.respondida &&
                            !r.oculta &&
                            (moderar || state.esMiTienda(r.puntoId)))
                          AppButton(
                            label: 'Responder',
                            icon: Icons.reply_rounded,
                            secondary: true,
                            expand: false,
                            onPressed: () => _hoja(
                              context,
                              _FormRespuesta(
                                titulo: 'Responder a ${r.autor}',
                                detalle: r.comentario.isEmpty
                                    ? '${r.estrellas} estrellas, sin comentario.'
                                    : '«${r.comentario}»',
                                para: r.autor,
                                enviar: (texto) =>
                                    state.responderResena(r, texto),
                              ),
                            ),
                          ),
                        if (moderar)
                          AppButton(
                            label: r.oculta ? 'Volver a mostrar' : 'Ocultar',
                            icon: r.oculta
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            secondary: true,
                            expand: false,
                            onPressed: () async {
                              await state.ocultarResena(r, !r.oculta);
                              if (context.mounted) {
                                mostrarMensaje(
                                  context,
                                  r.oculta ? 'Reseña visible otra vez' : 'Reseña oculta: ya no cuenta en el promedio',
                                );
                              }
                            },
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
  }
}
