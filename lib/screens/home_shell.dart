import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/punto_distribucion.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_background.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'detalle_screen.dart';
import 'favoritas_screen.dart';
import 'inicio_screen.dart';
import 'mapa_screen.dart';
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

  static const _destinos = [
    ('Inicio', Icons.home_outlined, Icons.home_rounded),
    ('Puntos', Icons.list_alt_outlined, Icons.list_alt_rounded),
    ('Mapa', Icons.map_outlined, Icons.map_rounded),
    ('Mis zonas', Icons.favorite_border_rounded, Icons.favorite_rounded),
    ('Perfil', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  void irA(int tab) => setState(() => _tab = tab);

  void abrirDetalle(PuntoDistribucion punto) =>
      Navigator.push(context, appRoute(context, DetalleScreen(punto: punto)));

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final ancho = MediaQuery.sizeOf(context).width >= 900;
    _revisarTutorial(state.tutorialPendiente);
    final pantallas = [
      const InicioScreen(),
      const PuntosScreen(),
      const MapaScreen(),
      const FavoritasScreen(),
      const PerfilScreen(),
    ];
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
      child: KeyedSubtree(key: ValueKey(_tab), child: pantallas[_tab]),
    );
    if (state.usuario == null) return const SizedBox.shrink();
    return Scaffold(
      body: AppBackground(
        child: ancho
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: _tab,
                    onDestinationSelected: irA,
                    labelType: NavigationRailLabelType.all,
                    leading: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: _RailBrand(),
                    ),
                    destinations: [
                      for (final d in _destinos)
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
              onDestinationSelected: irA,
              destinations: [
                for (final d in _destinos)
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
  const TabScroll({super.key, required this.children, this.onRefresh});
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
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
          width: 980,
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
