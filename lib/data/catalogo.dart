import '../models/punto_distribucion.dart';

String normalizar(String texto) {
  var result = texto.toLowerCase().trim();
  const acentos = 'áéíóúü';
  const simples = 'aeiouu';
  for (var i = 0; i < acentos.length; i++) {
    result = result.replaceAll(acentos[i], simples[i]);
  }
  return result;
}

List<PuntoDistribucion> filtrarCatalogo(
  List<PuntoDistribucion> puntos, {
  String zona = 'Todas las zonas',
  String tipo = 'Todos',
  String estado = 'Todos los estados',
  String consulta = '',
  String orden = 'Recomendados',
}) {
  final palabras = normalizar(consulta).split(RegExp(r'\s+'));
  final resultado = puntos.where((p) {
    final texto = normalizar(
      '${p.nombre} ${p.zona} ${p.direccion} ${p.tipoInsumo}',
    );
    return (zona == 'Todas las zonas' || p.zona == zona) &&
        (tipo == 'Todos' || p.tipoInsumo == tipo) &&
        (estado == 'Todos los estados' || p.estado == estado) &&
        palabras.every(texto.contains);
  }).toList();
  if (orden == 'Menor precio') {
    resultado.sort((a, b) => a.precio.compareTo(b.precio));
  } else if (orden == 'Más recientes') {
    resultado.sort(
      (a, b) => b.ultimaActualizacion.compareTo(a.ultimaActualizacion),
    );
  } else if (orden == 'Nombre') {
    resultado.sort(
      (a, b) => normalizar(a.nombre).compareTo(normalizar(b.nombre)),
    );
  }
  return resultado;
}
