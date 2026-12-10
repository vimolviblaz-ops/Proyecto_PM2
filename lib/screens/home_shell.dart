import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/punto_distribucion.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/effects/staggered_entrance.dart';
import '../state/app_state.dart';
import 'admin_screen.dart';
import 'detalle_screen.dart';
import 'favoritas_screen.dart';
import 'inicio_screen.dart';
import 'mapa_screen.dart';
import 'mi_tienda_screen.dart';
import 'panel_admin_screen.dart';
import 'perfil_screen.dart';
import 'puntos_screen.dart';
import 'tutorial_screen.dart';

/// Navegación principal: barra inferior en móvil y riel lateral en pantallas
/// anchas (web y tablet).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<HomeShell> createState() => HomeShellState();

  static HomeShellState? of(BuildContext context) =>
      context.findAncestorStateOfType<HomeShellState>();
}

class HomeShellState extends State<HomeShell> {
  late int _tab = widget.initialTab;

  bool _tutorialAbierto = false;

  /// La primera vez que se entra con una cuenta, abre la bienvenida.
  void _revisarTutorial(bool pendiente) {
    if (!pendiente || _tutorialAbierto) return;
    _tutorialAbierto = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.push(context, fadeRoute(context, const TutorialScreen()));
      }
    });
  }

  /// Pestañas de cada rol: el comprador busca y opina, el negocio
  /// administra su tienda y la administración supervisa todo.
  static List<(String, IconData, IconData, Widget)> destinosPara(
    AppState state,
  ) {
    const puntos = (
      'Puntos',
      Icons.list_alt_outlined,
      Icons.list_alt_rounded,
      PuntosScreen(),
    );
    const mapa = ('Mapa', Icons.map_outlined, Icons.map_rounded, MapaScreen());
    const perfil = (
      'Perfil',
      Icons.person_outline_rounded,
      Icons.person_rounded,
      PerfilScreen(),
    );
    if (state.esAdmin) {
      return const [
        (
          'Panel',
          Icons.insights_outlined,
          Icons.insights_rounded,
          PanelAdminScreen(),
        ),
        (
          'Gestión',
          Icons.admin_panel_settings_outlined,
          Icons.admin_panel_settings_rounded,
          AdminScreen(enPestana: true),
        ),
        puntos,
        mapa,
        perfil,
      ];
    }
    if (state.esNegocio) {
      return const [
        (
          'Mi tienda',
          Icons.storefront_outlined,
          Icons.storefront_rounded,
          MiTiendaScreen(),
        ),
        (
          'Clientes',
          Icons.forum_outlined,
          Icons.forum_rounded,
          ClientesScreen(),
        ),
        puntos,
        mapa,
        perfil,
      ];
    }
    return const [
      ('Inicio', Icons.home_outlined, Icons.home_rounded, InicioScreen()),
      puntos,
      mapa,
      (
        'Mis zonas',
        Icons.favorite_border_rounded,
        Icons.favorite_rounded,
        FavoritasScreen(),
      ),
      perfil,
    ];
  }

  /// Va a la pestaña con ese nombre (si el rol la tiene).
  void irA(String nombre) {
    final i = destinosPara(AppScope.read(context))
        .indexWhere((d) => d.$1 == nombre);
    if (i >= 0) setState(() => _tab = i);
  }

  void _irAIndice(int i) => setState(() => _tab = i);

  void abrirDetalle(PuntoDistribucion punto) =>
      Navigator.push(context, appRoute(context, DetalleScreen(punto: punto)));

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final ancho = MediaQuery.sizeOf(context).width >= 900;
    _revisarTutorial(state.tutorialPendiente);
    final destinos = destinosPara(state);
    if (_tab >= destinos.length) _tab = 0;
    final rol = state.usuario?.rolEfectivo ?? '';
    final body = AnimatedSwitcher(
      duration: motion(context, AppMotion.normal),
      switchInCurve: AppMotion.out,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .015),
            end: Offset.zero,
          ).animate(a),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey('$rol$_tab'), child: destinos[_tab].$4),
    );
    if (state.usuario == null) return const SizedBox.shrink();
    return Scaffold(
      body: AppBackground(
        child: ancho
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: _tab,
                    onDestinationSelected: _irAIndice,
                    labelType: NavigationRailLabelType.all,
                    leading: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: _RailBrand(),
                    ),
                    destinations: [
                      for (final d in destinos)
                        NavigationRailDestination(
                          icon: Icon(d.$2),
                          selectedIcon: Icon(d.$3),
                          label: Text(context.type.caps(d.$1)),
                        ),
                    ],
                  ),
                  VerticalDivider(width: 1, color: context.palette.border),
                  Expanded(child: body),
                ],
              )
            : body,
      ),
      bottomNavigationBar: ancho
          ? null
          : NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: _irAIndice,
              destinations: [
                for (final d in destinos)
                  NavigationDestination(
                    icon: Icon(d.$2),
                    selectedIcon: Icon(d.$3),
                    label: context.type.caps(d.$1),
                  ),
              ],
            ),
    );
  }
}

class _RailBrand extends StatelessWidget {
  const _RailBrand();
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.dark ? p.surface : p.textPrimary,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.dark ? p.border : Colors.white, width: 2),
        boxShadow: [BoxShadow(color: p.accent, offset: const Offset(3, 3))],
      ),
      child: Text(
        'A',
        style: context.type
            .hero(20)
            .copyWith(color: p.dark ? p.accent : Colors.white),
      ),
    );
  }
}

/// Contenido desplazable estándar de una pestaña, con pull-to-refresh.
class TabScroll extends StatelessWidget {
  const TabScroll({
    super.key,
    required this.children,
    this.onRefresh,
    this.ancho = 980,
  });
  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  /// Ancho máximo del contenido (Mi cuenta usa más en la web).
  final double ancho;
  @override
  Widget build(BuildContext context) {
    final list = ListView(
      padding: const EdgeInsets.fromLTRB(
        Space.screen,
        Space.l,
        Space.screen,
        Space.xxl,
      ),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        MaxWidth(
          width: ancho,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ],
    );
    return SafeArea(
      bottom: false,
      child: onRefresh == null
          ? list
          : RefreshIndicator(
              color: context.palette.accent,
              onRefresh: onRefresh!,
              child: list,
            ),
    );
  }
}
