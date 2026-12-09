import 'package:abasto_zona/data/catalogo.dart';
import 'package:abasto_zona/data/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final puntos = crearDatosDemo();
  test('Busca palabras sin tildes, en cualquier orden y con espacios', () {
    expect(filtrarCatalogo(puntos, consulta: '  america NORTE ').single.id, 1);
    expect(filtrarCatalogo(puntos, consulta: 'almacen centro').single.id, 4);
  });
  test('Ordena por precio sin cambiar el catálogo original', () {
    final resultado = filtrarCatalogo(puntos, orden: 'Menor precio');
    expect(resultado.first.nombre, 'Agua de mi Barrio');
    expect(puntos.first.id, 1);
    expect(
      filtrarCatalogo(
        puntos,
        tipo: 'Agua',
        estado: 'Disponible',
      ).map((p) => p.id),
      [2, 10],
    );
  });
}
