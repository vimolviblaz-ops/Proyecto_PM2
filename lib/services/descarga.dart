import 'descarga/descarga_stub.dart'
    if (dart.library.js_interop) 'descarga/descarga_web.dart'
    as impl;

/// Descarga un archivo de texto. En la web lo baja el navegador y devuelve
/// true; en Android devuelve false y la app ofrece copiarlo.
bool descargarTexto(String nombre, String contenido, String tipo) =>
    impl.descargarTexto(nombre, contenido, tipo);
