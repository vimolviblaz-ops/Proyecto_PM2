import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/highlight_title.dart';
import '../widgets/effects/blinking_cursor.dart';
import '../widgets/effects/micro.dart';
import '../widgets/effects/staggered_entrance.dart';

class _Paso {
  const _Paso(this.icono, this.titulo, this.resaltado, this.texto);
  final IconData icono;
  final String titulo, resaltado, texto;
}

/// Bienvenida y mini tutorial de la primera vez. Se puede saltar y se
/// vuelve a ver desde Perfil.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});
  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final _pagina = PageController();
  int _actual = 0;

  List<_Paso> _pasos(bool admin, bool invitado) => [
    const _Paso(
      Icons.storefront_rounded,
      'Tu zona, más a mano',
      'más a mano',
      'Mira dónde hay gas, agua e insumos en Cochabamba antes de salir de casa.',
    ),
    const _Paso(
      Icons.inventory_2_outlined,
      'Entra a la bodega',
      'bodega',
      'Al abrir una tienda se despliega su bodega: cada estante es una sección y sus cajas muestran si hay, si quedan pocas o si se acabó.',
    ),
    _Paso(
      Icons.campaign_outlined,
      'Avisa en tres toques',
      'tres toques',
      invitado
          ? 'Con una cuenta gratuita puedes reportar el estado, opinar con estrellas, llamar y presentar quejas.'
          : 'Reporta el estado, deja una reseña con estrellas, llama a la tienda o presenta una queja.',
    ),
    const _Paso(
      Icons.notifications_active_outlined,
      'Te avisamos',
      'avisamos',
      'Guarda tus zonas: cuando algo cambia o responden tu queja suena un aviso y aparece a la derecha. Todo está en la campana.',
    ),
    if (admin)
      const _Paso(
        Icons.admin_panel_settings_outlined,
        'Eres administrador',
        'administrador',
        'Desde Perfil abre el panel: gestiona puntos, revisa reportes, responde quejas y asigna roles.',
      ),
  ];

  Future<void> _terminar() async {
    final nav = Navigator.of(context);
    await AppScope.read(context).marcarTutorialVisto();
    nav.pop();
  }

  @override
  void dispose() {
    _pagina.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final t = context.type;
    final u = state.usuario;
    final pasos = _pasos(state.esAdmin, state.esInvitado);
    final ultimo = _actual == pasos.length - 1;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: MaxWidth(
            width: 560,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
                  child: Row(
                    children: [
                      Text(
                        '${(_actual + 1).toString().padLeft(2, '0')} / ${pasos.length.toString().padLeft(2, '0')}',
                        style: t.mono(13, 600),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TypewriterText(
                      u == null || u.esInvitado
                          ? '¡Hola! Te mostramos lo básico.'
                          : '¡Bienvenida, ${u.primerNombre}!',
                      style: t.mono(15, 600).copyWith(color: p.accent),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pagina,
                    itemCount: pasos.length,
                    onPageChanged: (i) => setState(() => _actual = i),
                    itemBuilder: (c, i) => _Diapositiva(paso: pasos[i]),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < pasos.length; i++)
                      AnimatedContainer(
                        duration: motion(context, AppMotion.normal),
                        curve: AppMotion.out,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _actual ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _actual ? p.accent : p.border,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                  child: Row(
                    children: [
                      if (!ultimo) ...[
                        TextButton(
                          onPressed: _terminar,
                          child: const Text('Saltar'),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: AppButton(
                          label: ultimo ? 'Empezar' : 'Siguiente',
                          icon: ultimo
                              ? Icons.check_rounded
                              : Icons.arrow_forward_rounded,
                          onPressed: ultimo
                              ? _terminar
                              : () => _pagina.nextPage(
                                  duration: motion(context, AppMotion.slow),
                                  curve: AppMotion.out,
                                ),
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
}

class _Diapositiva extends StatelessWidget {
  const _Diapositiva({required this.paso});
  final _Paso paso;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Reveal(
            child: Center(
              child: PulseGlow(
                color: p.accent,
                child: PopIn(
                  angle: 0,
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      color: p.accent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: p.textPrimary,
                          offset: const Offset(5, 5),
                        ),
                      ],
                    ),
                    child: Icon(paso.icono, size: 64, color: p.onAccent),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 36),
          Reveal(
            index: 1,
            child: Semantics(
              header: true,
              child: HighlightTitle(
                paso.titulo,
                highlight: paso.resaltado,
                style: t.display(34),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Reveal(index: 2, child: Text(paso.texto, style: t.body(16.5))),
        ],
      ),
    );
  }
}
