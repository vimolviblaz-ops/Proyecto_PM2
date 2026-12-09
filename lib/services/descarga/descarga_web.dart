import 'dart:js_interop';

import 'package:web/web.dart' as web;

bool descargarTexto(String nombre, String contenido, String tipo) {
  final blob = web.Blob([contenido.toJS].toJS, web.BlobPropertyBag(type: tipo));
  final url = web.URL.createObjectURL(blob);
  final a = web.HTMLAnchorElement()
    ..href = url
    ..download = nombre
    ..style.display = 'none';
  web.document.body?.append(a);
  a.click();
  a.remove();
  web.URL.revokeObjectURL(url);
  return true;
}
