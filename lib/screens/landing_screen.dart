import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/motion.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({
    super.key,
    required this.onExplore,
    required this.onFavorites,
    required this.onCommunity,
    required this.onAccount,
    this.nombreCuenta,
  });
  final void Function(String) onExplore;
  final String? nombreCuenta;
  final ValueChanged<bool> onAccount;
  final VoidCallback onFavorites, onCommunity;
  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final _abastos = GlobalKey(), _how = GlobalKey();
  void _scroll(GlobalKey section) {
    final context = section.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: motionDuration(context, 650),
        curve: Curves.easeInOutCubic,
        alignment: .04,
      );
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) =>
        box.maxWidth < 860 ? _mobile(box) : _desktop(context),
  );

  // ───────────────────────── Móvil ─────────────────────────

  Widget _mobile(BoxConstraints box) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Theme(
      data: appDarkTheme(),
      child: Scaffold(
        backgroundColor: AppColors.dark,
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _splash(box.maxHeight),
              Theme(
                data: appTheme(),
                child: Material(
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InfoStrip(
                        text: 'Consulta sin cuenta',
                        action: 'Explorar',
                        onAction: () => widget.onExplore('Todos'),
                      ),
                      Padding(
                        key: _abastos,
                        padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
                        child: _mobileCategories(),
                      ),
                      Padding(
                        key: _how,
                        padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
                        child: _mobileHow(),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
                        child: _mobileOffline(),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 36, 20, 0),
                        child: _footer(false),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _splash(double height) {
    final nombre = widget.nombreCuenta;
    return Container(
      constraints: BoxConstraints(minHeight: height.isFinite ? height : 640),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1C1C1C), AppColors.dark, Color(0xFF101010)],
        ),
      ),
      child: ColoredBox(
        color: Colors.transparent,
        child: SafeArea(
          bottom: false,
          child: IntrinsicHeight(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 8, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Caps(
                          'Cochabamba · Bolivia',
                          size: 10,
                          color: Color(0xFFB5B3AE),
                        ),
                      ),
                      _menu(Colors.white),
                    ],
                  ),
                  const Spacer(),
                  const SizedBox(height: 48),
                  const Center(
                    child: Wordmark(
                      size: 24,
                      color: Colors.white,
                      centered: true,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Center(
                    child: Caps(
                      'Gas · Agua · Abastos',
                      size: 10,
                      color: Color(0xFFB5B3AE),
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: 48),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Lo esencial de tu barrio, a mano.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall!
                              .copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 24),
                        if (nombre != null)
                          Center(
                            child: Caps(
                              'Sesión iniciada · $nombre',
                              color: Colors.white,
                            ),
                          )
                        else ...[
                          FilledButton(
                            onPressed: () => widget.onAccount(false),
                            child: const Text('INICIAR SESIÓN'),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: () => widget.onAccount(true),
                            child: const Text('CREAR CUENTA'),
                          ),
                        ],
                        const SizedBox(height: 6),
                        TextButton(
                          onPressed: () => widget.onExplore('Todos'),
                          child: const Text('EXPLORAR COMO INVITADO'),
                        ),
                      ],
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

  Widget _menu(Color color) => PopupMenuButton<String>(
    tooltip: 'Abrir menú',
    iconColor: color,
    onSelected: (value) {
      switch (value) {
        case 'abastos':
          _scroll(_abastos);
        case 'como':
          _scroll(_how);
        case 'zonas':
          widget.onFavorites();
      }
    },
    itemBuilder: (_) => const [
      PopupMenuItem(value: 'abastos', child: Text('Abastos')),
      PopupMenuItem(value: 'como', child: Text('Cómo funciona')),
      PopupMenuItem(value: 'zonas', child: Text('Mis zonas')),
    ],
    icon: const Icon(Icons.menu_rounded),
  );

  Widget _mobileCategories() {
    Widget banner(String tipo, String title, String subtitle) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AspectRatio(
        aspectRatio: 2.2,
        child: CategoryBanner(
          tipo: tipo,
          title: title,
          subtitle: subtitle,
          onTap: () => widget.onExplore(tipo),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Caps('Categorías', size: 13)),
            InkWell(
              onTap: () => widget.onExplore('Todos'),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(Icons.chevron_right_rounded, size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        banner('Otros', 'Abastos', 'Insumos básicos de tu zona'),
        banner('Garrafa GLP', 'Gas GLP', 'Puntos de distribución de garrafas'),
        banner('Agua', 'Agua', 'Bidones y recargas cerca de casa'),
        const Text(
          'Fotografías ilustrativas.',
          style: TextStyle(fontSize: 11, color: AppColors.muted),
        ),
      ],
    );
  }

  Widget _mobileHow() {
    const steps = [
      ('Elige tu zona', 'Filtra por barrio, insumo y disponibilidad.'),
      (
        'Revisa los detalles',
        'Precio, horario, dirección y fecha de actualización.',
      ),
      ('Guarda y aporta', 'Ten tus zonas a mano y reporta lo que confirmaste.'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Caps('Cómo funciona', size: 13),
        const SizedBox(height: 8),
        for (final (i, step) in steps.indexed)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 40,
                  child: Caps('0${i + 1}', size: 12, color: AppColors.muted),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.$1,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        step.$2,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _mobileOffline() => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: AppColors.dark,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Caps('Sin conexión', size: 10, color: Color(0xFFB5B3AE)),
        const SizedBox(height: 12),
        Text(
          'Tu zona, también sin internet.',
          style: Theme.of(context).textTheme.headlineSmall!
              .copyWith(color: Colors.white),
        ),
        const SizedBox(height: 10),
        const Text(
          'Guarda tus zonas y consulta la información en tu dispositivo, sin crear una cuenta.',
          style: TextStyle(color: Color(0xFFCFCDC8), height: 1.6),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: widget.onFavorites,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.ink,
          ),
          child: const Text('IR A MIS ZONAS'),
        ),
      ],
    ),
  );

  // ───────────────────────── Escritorio ─────────────────────────

  Widget _desktop(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 860;
          final fullNav =
              box.maxWidth >= 980 &&
              MediaQuery.textScalerOf(context).scale(16) <= 20;
          final padding = wide ? 48.0 : 22.0;
          return SingleChildScrollView(
            child: Column(
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1336),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: padding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Row(
                              children: [
                                const Expanded(child: BrandMark()),
                                if (fullNav) ...[
                                  TextButton(
                                    onPressed: () => _scroll(_abastos),
                                    child: const Text('Abastos'),
                                  ),
                                  const SizedBox(width: 12),
                                  TextButton(
                                    onPressed: () => _scroll(_how),
                                    child: const Text('Cómo funciona'),
                                  ),
                                  const SizedBox(width: 12),
                                  TextButton(
                                    onPressed: widget.onFavorites,
                                    child: const Text('Mis zonas'),
                                  ),
                                  const SizedBox(width: 24),
                                  _accountActions(),
                                ] else
                                  PopupMenuButton<String>(
                                    tooltip: 'Abrir menú',
                                    onSelected: (value) {
                                      switch (value) {
                                        case 'abastos':
                                          _scroll(_abastos);
                                        case 'como':
                                          _scroll(_how);
                                        case 'zonas':
                                          widget.onFavorites();
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'abastos',
                                        child: Text('Abastos'),
                                      ),
                                      PopupMenuItem(
                                        value: 'como',
                                        child: Text('Cómo funciona'),
                                      ),
                                      PopupMenuItem(
                                        value: 'zonas',
                                        child: Text('Mis zonas'),
                                      ),
                                    ],
                                    icon: const Icon(Icons.menu_rounded),
                                  ),
                              ],
                            ),
                          ),
                          if (!fullNav) _accountActions(),
                          const SizedBox(height: 28),
                          Reveal(child: _hero(wide)),
                          const SizedBox(height: 40),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            child: Wrap(
                              spacing: wide ? 62 : 24,
                              runSpacing: 20,
                              children: const [
                                _Benefit(
                                  Icons.location_on_outlined,
                                  'Encuentra por zona',
                                ),
                                _Benefit(
                                  Icons.fact_check_outlined,
                                  'Revisa disponibilidad y precios',
                                ),
                                _Benefit(
                                  Icons.offline_pin_outlined,
                                  'Guarda tus zonas sin conexión',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 52),
                          _abastosSection(wide),
                          const SizedBox(height: 64),
                          _categories(wide),
                          const SizedBox(height: 76),
                          _howSection(wide),
                          const SizedBox(height: 72),
                          _offline(wide),
                          const SizedBox(height: 70),
                          _footer(wide),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );

  Widget _accountActions() {
    final nombre = widget.nombreCuenta;
    if (nombre != null) {
      return Text(
        'Sesión iniciada',
        semanticsLabel: 'Sesión iniciada como $nombre',
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton(
          onPressed: () => widget.onAccount(false),
          child: const Text('Iniciar sesión'),
        ),
        FilledButton(
          onPressed: () => widget.onAccount(true),
          child: const Text('Crear cuenta'),
        ),
      ],
    );
  }

  Widget _hero(bool wide) {
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.location_on_outlined, size: 17, color: AppColors.green),
            SizedBox(width: 7),
            Expanded(
              child: Text(
                'Cochabamba, Bolivia',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Lo esencial de tu barrio, a mano.',
          style: TextStyle(
            fontSize: wide ? 66 : 43,
            height: 1.08,
            letterSpacing: wide ? -2.6 : -1.5,
            fontWeight: FontWeight.w600,
            color: AppColors.green,
          ),
        ),
        const SizedBox(height: 24),
        const ConstrainedCopy(
          'Gas, agua y abastos, más cerca. Consulta disponibilidad, revisa precios y encuentra dónde conseguir lo que necesitas antes de salir.',
        ),
        const SizedBox(height: 30),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: () => widget.onExplore('Todos'),
              icon: const Icon(Icons.search_rounded, size: 20),
              label: const Text('Explorar mi zona'),
            ),
            TextButton.icon(
              onPressed: () => widget.onExplore('Otros'),
              icon: const Icon(Icons.shopping_basket_outlined, size: 20),
              label: const Text('Ver abastos'),
            ),
          ],
        ),
        const SizedBox(height: 26),
        const Text(
          'Sin cuenta para consultar. Con tus zonas siempre a mano.',
          style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.7),
        ),
      ],
    );
    final photo = AspectRatio(
      aspectRatio: wide ? 1.08 : 1.13,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: const PhotoHover(child: Foto('assets/photos/market.jpg')),
            ),
          ),
          Positioned(
            left: 18,
            bottom: 18,
            right: 18,
            child: Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.pale,
                    foregroundColor: AppColors.green,
                    child: Icon(Icons.storefront_outlined),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Una compra mejor informada',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Consulta antes de salir de casa.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Positioned(right: 16, top: 16, child: _PhotoNote()),
        ],
      ),
    );
    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 10, child: copy),
              const SizedBox(width: 54),
              Expanded(flex: 11, child: photo),
            ],
          )
        : Column(children: [copy, const SizedBox(height: 30), photo]);
  }

  Widget _abastosSection(bool wide) => Container(
    key: _abastos,
    padding: EdgeInsets.all(wide ? 34 : 22),
    decoration: BoxDecoration(
      color: AppColors.pale,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tu despensa empieza\nen el barrio.',
          style: Theme.of(context).textTheme.headlineLarge!.copyWith(
            fontSize: wide ? 42 : 31,
            height: 1.14,
            letterSpacing: -1.5,
          ),
        ),
        const SizedBox(height: 16),
        const ConstrainedCopy(
          'Dale una vuelta a los abastos de tu zona. Encuentra insumos básicos y compara la información disponible en un solo lugar.',
        ),
        const SizedBox(height: 26),
        LayoutBuilder(
          builder: (context, constraints) {
            final image = ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: const AspectRatio(
                aspectRatio: 1.7,
                child: PhotoHover(child: Foto('assets/photos/groceries.jpg')),
              ),
            );
            final info = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.shopping_basket_outlined,
                  size: 36,
                  color: AppColors.green,
                ),
                const SizedBox(height: 18),
                Text(
                  'Más opciones para\nlo de todos los días.',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Precios referenciales, horarios y disponibilidad para que prepares tu próxima compra.',
                  style: TextStyle(color: AppColors.muted, height: 1.7),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const Key('landing-abastos'),
                  onPressed: () => widget.onExplore('Otros'),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Explorar abastos'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Las fotografías son ilustrativas.',
                  style: TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ],
            );
            return constraints.maxWidth > 740
                ? Row(
                    children: [
                      Expanded(flex: 6, child: image),
                      const SizedBox(width: 36),
                      Expanded(flex: 4, child: info),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [image, const SizedBox(height: 24), info],
                  );
          },
        ),
      ],
    ),
  );

  Widget _categories(bool wide) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'También cerca de ti',
        style: Theme.of(context).textTheme.headlineLarge!
            .copyWith(fontSize: wide ? 35 : 28),
      ),
      const SizedBox(height: 12),
      const Text(
        'Lo indispensable para que tu hogar siga en marcha.',
        style: TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 24),
      LayoutBuilder(
        builder: (context, constraints) {
          final gas = _CategoryCard(
            tipo: 'Garrafa GLP',
            title: 'Gas para tu hogar',
            description: 'Consulta puntos de distribución de GLP.',
            onTap: () => widget.onExplore('Garrafa GLP'),
          );
          final water = _CategoryCard(
            tipo: 'Agua',
            title: 'Agua para cada día',
            description: 'Revisa puntos y precios referenciales.',
            onTap: () => widget.onExplore('Agua'),
          );
          return constraints.maxWidth > 640
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: gas),
                    const SizedBox(width: 24),
                    Expanded(child: water),
                  ],
                )
              : Column(children: [gas, const SizedBox(height: 24), water]);
        },
      ),
    ],
  );

  Widget _howSection(bool wide) => Column(
    key: _how,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Sal de casa con un plan.',
        style: Theme.of(context).textTheme.headlineLarge!
            .copyWith(fontSize: wide ? 36 : 29),
      ),
      const SizedBox(height: 24),
      LayoutBuilder(
        builder: (context, constraints) {
          final steps = [
            const _Step(
              '1',
              'Elige tu zona',
              'Filtra por barrio, insumo y disponibilidad para encontrar los puntos que te interesan.',
              Icons.tune_rounded,
            ),
            const _Step(
              '2',
              'Revisa los detalles',
              'Consulta precio, horario, dirección, teléfono y la fecha de actualización.',
              Icons.storefront_outlined,
            ),
            const _Step(
              '3',
              'Guarda y aporta',
              'Ten tus zonas favoritas a mano y actualiza el estado que hayas podido confirmar.',
              Icons.bookmark_add_outlined,
            ),
          ];
          return constraints.maxWidth > 760
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: steps
                      .map(
                        (step) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 30),
                            child: step,
                          ),
                        ),
                      )
                      .toList(),
                )
              : Column(
                  children: steps
                      .map(
                        (step) => Padding(
                          padding: const EdgeInsets.only(bottom: 26),
                          child: step,
                        ),
                      )
                      .toList(),
                );
        },
      ),
    ],
  );

  Widget _offline(bool wide) => Container(
    padding: EdgeInsets.all(wide ? 40 : 25),
    decoration: BoxDecoration(
      color: AppColors.dark,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.offline_pin_outlined, color: AppColors.lime, size: 36),
        const SizedBox(height: 20),
        Text(
          'Tu zona también\nsin conexión.',
          style: TextStyle(
            fontSize: wide ? 38 : 29,
            height: 1.14,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 14),
        const ConstrainedCopy(
          'Guarda tus zonas y consulta la información en tu dispositivo. El modo local incluye datos de ejemplo que puedes explorar y actualizar sin crear una cuenta.',
          light: true,
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          onPressed: widget.onFavorites,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.green,
          ),
          icon: const Icon(Icons.bookmark_border_rounded),
          label: const Text('Ir a mis zonas'),
        ),
      ],
    ),
  );

  Widget _footer(bool wide) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Divider(),
      const SizedBox(height: 26),
      const BrandMark(),
      const SizedBox(height: 14),
      const ConstrainedCopy(
        'Información útil para las compras de tu barrio. Los precios y estados pueden cambiar: confirma antes de desplazarte.',
      ),
      const SizedBox(height: 20),
      Wrap(
        spacing: 24,
        runSpacing: 12,
        children: [
          TextButton(
            onPressed: () => widget.onExplore('Todos'),
            child: const Text('Explorar puntos'),
          ),
          TextButton(
            onPressed: widget.onCommunity,
            child: const Text('Abrir modo Comunidad'),
          ),
          TextButton(
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'AbastoZona',
              applicationVersion: '1.3.0',
              children: const [
                Text(
                  'Proyecto de Programación Móvil · Universidad Privada del Valle.\n\nEl modo local incluye datos de ejemplo y guarda tus cambios en este dispositivo. Comunidad requiere conexión. Las fotografías representan categorías, no establecimientos reales.\n\nFotografías de Unsplash. Tipografía Manrope, de Mikhail Sharanda y colaboradores.',
                ),
              ],
            ),
            child: const Text('Acerca de AbastoZona'),
          ),
        ],
      ),
      const SizedBox(height: 22),
      const Text(
        'Hecho para tener el barrio más a mano.',
        style: TextStyle(color: AppColors.muted, fontSize: 12),
      ),
      const SizedBox(height: 32),
    ],
  );
}

class ConstrainedCopy extends StatelessWidget {
  const ConstrainedCopy(this.text, {super.key, this.light = false});
  final String text;
  final bool light;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 600),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 16,
        height: 1.8,
        color: light ? const Color(0xFFDEEBE1) : AppColors.muted,
      ),
    ),
  );
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 22, color: AppColors.green),
      const SizedBox(width: 10),
      Flexible(
        child: Text(
          text,
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
      ),
    ],
  );
}

class _PhotoNote extends StatelessWidget {
  const _PhotoNote();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .94),
      borderRadius: BorderRadius.circular(6),
    ),
    child: const Text(
      'Fotografía ilustrativa',
      style: TextStyle(color: AppColors.ink, fontSize: 10),
    ),
  );
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.tipo,
    required this.title,
    required this.description,
    required this.onTap,
  });
  final String tipo, title, description;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.canvas,
    borderRadius: BorderRadius.circular(6),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 2.1,
            child: PhotoHover(child: Foto(fotoInsumo(tipo))),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                const Icon(Icons.arrow_forward_rounded, color: AppColors.green),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step(this.number, this.title, this.description, this.icon);
  final String number, title, description;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.pale,
            foregroundColor: AppColors.green,
            child: Text(
              number,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 14),
          Icon(icon, color: AppColors.green, size: 25),
        ],
      ),
      const SizedBox(height: 18),
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 10),
      Text(
        description,
        style: const TextStyle(color: AppColors.muted, height: 1.8),
      ),
    ],
  );
}
