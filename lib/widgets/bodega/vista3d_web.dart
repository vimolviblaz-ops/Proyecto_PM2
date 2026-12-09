import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import 'vista3d.dart';

/// La versión sin sombreadores (vista previa en otros servidores) no
/// incluye la escena 3D.
const _sin3D = bool.fromEnvironment('SIN_SHADERS');

bool get hay3D => !_sin3D;

int _siguiente = 0;

Widget vista3D({
  required String url,
  required void Function(Evento3D) alEvento,
}) => _Vista3D(url: url, alEvento: alEvento);

class _Vista3D extends StatefulWidget {
  const _Vista3D({required this.url, required this.alEvento});
  final String url;
  final void Function(Evento3D) alEvento;
  @override
  State<_Vista3D> createState() => _Vista3DState();
}

class _Vista3DState extends State<_Vista3D> {
  late final String _tipo = 'bodega3d-${_siguiente++}';
  late final web.HTMLIFrameElement _marco;
  JSFunction? _oyente;

  @override
  void initState() {
    super.initState();
    _marco = web.document.createElement('iframe') as web.HTMLIFrameElement
      ..src = widget.url
      ..title = 'Bodega en 3D'
      ..setAttribute('loading', 'eager')
      ..setAttribute('allow', 'fullscreen');
    _marco.style
      ..border = '0'
      ..width = '100%'
      ..height = '100%'
      ..backgroundColor = 'transparent';
    ui_web.platformViewRegistry.registerViewFactory(_tipo, (int _) => _marco);
    _oyente = ((web.MessageEvent e) {
      if (e.source != _marco.contentWindow) return;
      final datos = e.data;
      if (datos == null || !datos.isA<JSObject>()) return;
      final obj = datos as JSObject;
      final tipo = obj.getProperty<JSAny?>('bodega3d'.toJS);
      if (tipo == null || !tipo.isA<JSString>()) return;
      switch ((tipo as JSString).toDart) {
        case 'listo':
          widget.alEvento(Listo3D());
        case 'error':
          widget.alEvento(Error3D());
        case 'scroll':
          final dy = obj.getProperty<JSAny?>('dy'.toJS);
          if (dy != null && dy.isA<JSNumber>()) {
            widget.alEvento(Scroll3D((dy as JSNumber).toDartDouble));
          }
      }
    }).toJS;
    web.window.addEventListener('message', _oyente);
  }

  @override
  void dispose() {
    web.window.removeEventListener('message', _oyente);
    // Detiene el bucle de dibujo de la escena al salir.
    _marco.src = 'about:blank';
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HtmlElementView(viewType: _tipo);
}
