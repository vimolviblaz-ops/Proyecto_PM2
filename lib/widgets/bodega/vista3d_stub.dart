import 'package:material_ui/material_ui.dart';

import 'vista3d.dart';

/// Fuera de la web (pruebas, Android) se usa la escena dibujada.
bool get hay3D => false;

Widget vista3D({
  required String url,
  required void Function(Evento3D) alEvento,
}) => const SizedBox.shrink();
