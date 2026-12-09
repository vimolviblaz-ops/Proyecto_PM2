import 'package:material_ui/material_ui.dart';

import 'vista3d_stub.dart'
    if (dart.library.js_interop) 'vista3d_web.dart'
    as impl;

/// Mensajes que manda la escena 3D a la app.
sealed class Evento3D {}

class Listo3D extends Evento3D {}

class Error3D extends Evento3D {}

class Scroll3D extends Evento3D {
  Scroll3D(this.dy);
  final double dy;
}

/// true donde la tienda puede mostrarse en 3D real (la versión web).
bool get hay3D => impl.hay3D;

/// La tienda en 3D (WebGL) cargada desde `bodega3d/index.html`.
Widget vista3D({
  required String url,
  required void Function(Evento3D) alEvento,
}) => impl.vista3D(url: url, alEvento: alEvento);
