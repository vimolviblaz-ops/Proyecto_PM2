import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../theme/app_theme.dart';
import '../widgets/effects/staggered_entrance.dart';
import 'login_screen.dart';

/// Devuelve true si el usuario puede reportar o guardar zonas. Si está
/// explorando como invitado, le explica por qué necesita una cuenta y le
/// ofrece crearla.
Future<bool> exigirCuenta(BuildContext context, String accion) async {
  final state = AppScope.read(context);
  if (state.puedeParticipar) return true;
  final t = context.type;
  final crear = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Necesitas una cuenta', style: t.display(22)),
      content: Text(
        'Como invitado puedes consultar puntos, el mapa y los estados. Para $accion crea una cuenta gratuita: así cada reporte tiene un responsable.',
        style: t.body(15),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Seguir mirando'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Crear cuenta'),
        ),
      ],
    ),
  );
  if (crear == true && context.mounted) {
    final nav = Navigator.of(context, rootNavigator: true);
    final ruta = appRoute<void>(context, const LoginScreen());
    await state.cerrarSesion();
    nav.pushAndRemoveUntil(ruta, (_) => false);
  }
  return false;
}
