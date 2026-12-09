import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'vista3d.dart';

/// Dirección pública de la escena 3D; en Android se carga desde ahí (con
/// internet). Se puede cambiar con --dart-define=BODEGA3D_URL=...
const _base = String.fromEnvironment(
  'BODEGA3D_URL',
  defaultValue: 'https://abastozona.netlify.app/',
);

/// En Android la tienda 3D se abre en un WebView; en pruebas y otros
/// sistemas queda la escena dibujada.
bool get hay3D => !kIsWeb && Platform.isAndroid;

Widget vista3D({
  required String url,
  required void Function(Evento3D) alEvento,
}) => _Vista3D(url: Uri.parse(_base).resolve(url), alEvento: alEvento);

class _Vista3D extends StatefulWidget {
  const _Vista3D({required this.url, required this.alEvento});
  final Uri url;
  final void Function(Evento3D) alEvento;
  @override
  State<_Vista3D> createState() => _Vista3DState();
}

class _Vista3DState extends State<_Vista3D> {
  late final WebViewController _c = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setBackgroundColor(const Color(0x00000000))
    ..addJavaScriptChannel(
      'Bodega3D',
      onMessageReceived: (m) {
        try {
          final datos = jsonDecode(m.message) as Map<String, dynamic>;
          switch (datos['bodega3d']) {
            case 'listo':
              widget.alEvento(Listo3D());
            case 'error':
              widget.alEvento(Error3D());
          }
        } catch (_) {}
      },
    )
    ..setNavigationDelegate(
      NavigationDelegate(
        onWebResourceError: (e) {
          if (e.isForMainFrame ?? true) widget.alEvento(Error3D());
        },
      ),
    )
    ..loadRequest(widget.url);

  @override
  Widget build(BuildContext context) => WebViewWidget(
    controller: _c,
    // Solo el arrastre horizontal gira la tienda; el vertical desplaza la
    // pantalla como siempre.
    gestureRecognizers: const {
      Factory<HorizontalDragGestureRecognizer>(
        HorizontalDragGestureRecognizer.new,
      ),
    },
  );
}
