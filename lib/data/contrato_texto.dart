// Texto del contrato de afiliación. Lo usan la pantalla del contrato y el
// PDF, para que lo que se lee y lo que se firma sea exactamente lo mismo.
//
// Es un texto de proyecto académico: antes de usarlo con negocios reales
// debe revisarlo un abogado.

import '../models/usuario.dart';

class Clausula {
  const Clausula(this.titulo, this.texto, {this.destacada = false});
  final String titulo, texto;

  /// La cláusula de uso prohibido se muestra resaltada.
  final bool destacada;
}

String tituloContrato(String rol) => rol == Rol.administrador
    ? 'Contrato de administración de la plataforma AbastoZona'
    : 'Contrato de afiliación de negocios a AbastoZona';

/// Cláusulas del contrato según el rol de quien firma.
List<Clausula> clausulasContrato({
  required String rol,
  required String nombre,
  required String ci,
  String tienda = '',
}) {
  final admin = rol == Rol.administrador;
  final firmante = [
    nombre.isEmpty ? '[nombre completo]' : nombre,
    'con C.I. ${ci.isEmpty ? '[número]' : ci}',
    if (!admin && tienda.isNotEmpty) 'responsable de «$tienda»',
  ].join(', ');
  return [
    Clausula(
      'Primera. Partes',
      'Este contrato se celebra entre AbastoZona, plataforma de abastecimiento '
          'vecinal desarrollada en la Universidad Privada del Valle (Cochabamba), '
          'en adelante «la Plataforma», y $firmante, en adelante «'
          '${admin ? 'el Administrador' : 'el Negocio'}».',
    ),
    Clausula(
      'Segunda. Objeto',
      admin
          ? 'El Administrador acepta revisar y moderar la información de la '
                'Plataforma: verificar tiendas, atender quejas y reseñas, y vigilar '
                'que los negocios cumplan este contrato, con imparcialidad y sin usar '
                'la información para fines personales.'
          : 'El Negocio usará la Plataforma para informar a los vecinos sobre la '
                'disponibilidad, el precio y el horario de los insumos que vende (gas '
                'licuado de petróleo, agua, alimentos y otros), y para responder a '
                'las reseñas y quejas de sus clientes.',
    ),
    Clausula(
      'Tercera. Información veraz',
      admin
          ? 'El Administrador solo publicará datos comprobados y dejará '
                'constancia de cada decisión de moderación o suspensión.'
          : 'El Negocio se compromete a publicar precios, stock y horarios reales '
                'y actualizados, y a cobrar el precio publicado, en respeto del '
                'derecho a la información veraz de la Ley N.º 453, Ley General de '
                'los Derechos de las Usuarias y los Usuarios y de las Consumidoras '
                'y los Consumidores.',
    ),
    const Clausula(
      'Cuarta. Datos personales',
      'Los datos personales registrados (nombre, C.I., teléfono y dirección) se '
          'usan solo para identificar a las partes y contactar en caso de un '
          'reclamo. Se protegen conforme a los artículos 21 y 130 de la '
          'Constitución Política del Estado (intimidad y privacidad) y a la Ley '
          'N.º 164, Ley General de Telecomunicaciones y Tecnologías de '
          'Información y Comunicación. El titular puede pedir una copia o la '
          'corrección de sus datos desde «Mi cuenta».',
    ),
    Clausula(
      'Quinta. Uso prohibido',
      '${admin ? 'El Administrador hará cumplir esta cláusula. ' : ''}'
          'Está prohibido usar la Plataforma para ventas ilegales, entre otras: '
          'el contrabando; el agio y la especulación con precios; la '
          'comercialización ilegal de garrafas de GLP o de '
          'combustibles (Código Penal, art. 226 bis); la reventa a precios '
          'superiores a los oficiales; y la venta de productos vencidos, '
          'adulterados, robados o sin registro sanitario. La Plataforma registra '
          'cada cambio de precio, stock, horario y cada respuesta publicada. El '
          'Administrador puede revisar toda esa información, suspender la cuenta '
          'de forma inmediata y poner los antecedentes en conocimiento de la '
          'autoridad competente (ANH, defensa del consumidor o Ministerio '
          'Público) para que se actúe conforme a ley.',
      destacada: true,
    ),
    const Clausula(
      'Sexta. Vigencia',
      'El contrato rige desde su firma y por tiempo indefinido. Cualquiera de '
          'las partes puede darlo por terminado desde la Plataforma. El historial '
          'de cambios se conserva como respaldo aun después de terminarlo.',
    ),
    const Clausula(
      'Séptima. Ley aplicable y jurisdicción',
      'Este contrato se rige por las leyes del Estado Plurinacional de Bolivia. '
          'Las partes se someten a las autoridades competentes de la ciudad de '
          'Cochabamba para resolver cualquier controversia.',
    ),
  ];
}

/// Aclaración sobre el valor de la firma dibujada (va en el PDF).
const notaFirmaElectronica =
    'Firma electrónica simple: la firma fue dibujada en la Plataforma y queda '
    'ligada a este documento con una huella SHA-256. No reemplaza a la firma '
    'digital con certificado de la Ley N.º 164 (ADSIB); para un trámite '
    'formal, imprima este documento y fírmelo a mano.';
