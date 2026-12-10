// Datos de "Mi cuenta": perfil personal, preferencias de avisos, datos de la
// tienda, contrato de afiliación firmado y bitácora de actividad.
//
// Todo se guarda en el dispositivo (SQLite v7) por cuenta, con la clave
// `l:<id>` para cuentas locales y `c:<id>` para cuentas de Comunidad.

import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Datos personales de la persona. El teléfono es el dato principal de
/// contacto (WhatsApp) y es obligatorio para negocios y administradores.
class PerfilPersonal {
  const PerfilPersonal({
    this.nombreCompleto = '',
    this.ci = '',
    this.telefono = '',
    this.direccion = '',
    this.emergencia = '',
    this.avisos = const PreferenciasAvisos(),
    this.tienda = const DatosTienda(),
    this.passwordCambiada,
  });

  final String nombreCompleto, ci, telefono, direccion, emergencia;
  final PreferenciasAvisos avisos;
  final DatosTienda tienda;
  final DateTime? passwordCambiada;

  /// Datos mínimos para firmar el contrato.
  bool get completoParaContrato =>
      nombreCompleto.trim().isNotEmpty &&
      ci.trim().isNotEmpty &&
      telefono.trim().isNotEmpty &&
      direccion.trim().isNotEmpty;

  /// Porcentaje del perfil lleno (para la barra "perfil al 80 %").
  double get completitud {
    final campos = [nombreCompleto, ci, telefono, direccion, emergencia];
    return campos.where((c) => c.trim().isNotEmpty).length / campos.length;
  }

  PerfilPersonal copyWith({
    String? nombreCompleto,
    String? ci,
    String? telefono,
    String? direccion,
    String? emergencia,
    PreferenciasAvisos? avisos,
    DatosTienda? tienda,
    DateTime? passwordCambiada,
  }) => PerfilPersonal(
    nombreCompleto: nombreCompleto ?? this.nombreCompleto,
    ci: ci ?? this.ci,
    telefono: telefono ?? this.telefono,
    direccion: direccion ?? this.direccion,
    emergencia: emergencia ?? this.emergencia,
    avisos: avisos ?? this.avisos,
    tienda: tienda ?? this.tienda,
    passwordCambiada: passwordCambiada ?? this.passwordCambiada,
  );

  Map<String, Object?> toMap() => {
    'nombreCompleto': nombreCompleto,
    'ci': ci,
    'telefono': telefono,
    'direccion': direccion,
    'emergencia': emergencia,
    'avisos': avisos.toMap(),
    'tienda': tienda.toMap(),
    'passwordCambiada': passwordCambiada?.toIso8601String(),
  };

  factory PerfilPersonal.fromMap(Map<String, Object?> m) => PerfilPersonal(
    nombreCompleto: (m['nombreCompleto'] as String?) ?? '',
    ci: (m['ci'] as String?) ?? '',
    telefono: (m['telefono'] as String?) ?? '',
    direccion: (m['direccion'] as String?) ?? '',
    emergencia: (m['emergencia'] as String?) ?? '',
    avisos: PreferenciasAvisos.fromMap(
      (m['avisos'] as Map?)?.cast<String, Object?>() ?? const {},
    ),
    tienda: DatosTienda.fromMap(
      (m['tienda'] as Map?)?.cast<String, Object?>() ?? const {},
    ),
    passwordCambiada: DateTime.tryParse('${m['passwordCambiada'] ?? ''}'),
  );

  String toJson() => jsonEncode(toMap());
  factory PerfilPersonal.fromJson(String? s) => s == null || s.isEmpty
      ? const PerfilPersonal()
      : PerfilPersonal.fromMap(jsonDecode(s) as Map<String, Object?>);
}

/// Qué avisos quiere recibir la persona y en qué horario.
class PreferenciasAvisos {
  const PreferenciasAvisos({
    this.gasEnZona = true,
    this.respuestas = true,
    this.precios = false,
    this.desde = 7,
    this.hasta = 22,
  });
  final bool gasEnZona, respuestas, precios;

  /// Horas (0-23) entre las que se permiten avisos con sonido.
  final int desde, hasta;

  bool permiteHora(int hora) => desde <= hasta
      ? hora >= desde && hora < hasta
      : hora >= desde || hora < hasta;

  PreferenciasAvisos copyWith({
    bool? gasEnZona,
    bool? respuestas,
    bool? precios,
    int? desde,
    int? hasta,
  }) => PreferenciasAvisos(
    gasEnZona: gasEnZona ?? this.gasEnZona,
    respuestas: respuestas ?? this.respuestas,
    precios: precios ?? this.precios,
    desde: desde ?? this.desde,
    hasta: hasta ?? this.hasta,
  );

  Map<String, Object?> toMap() => {
    'gasEnZona': gasEnZona,
    'respuestas': respuestas,
    'precios': precios,
    'desde': desde,
    'hasta': hasta,
  };

  factory PreferenciasAvisos.fromMap(Map<String, Object?> m) =>
      PreferenciasAvisos(
        gasEnZona: (m['gasEnZona'] as bool?) ?? true,
        respuestas: (m['respuestas'] as bool?) ?? true,
        precios: (m['precios'] as bool?) ?? false,
        desde: (m['desde'] as int?) ?? 7,
        hasta: (m['hasta'] as int?) ?? 22,
      );
}

/// Datos legales de la tienda (solo cuentas de negocio).
class DatosTienda {
  const DatosTienda({this.razonSocial = '', this.nit = '', this.licencia = ''});
  final String razonSocial, nit, licencia;

  bool get completos => razonSocial.trim().isNotEmpty && nit.trim().isNotEmpty;

  Map<String, Object?> toMap() => {
    'razonSocial': razonSocial,
    'nit': nit,
    'licencia': licencia,
  };

  factory DatosTienda.fromMap(Map<String, Object?> m) => DatosTienda(
    razonSocial: (m['razonSocial'] as String?) ?? '',
    nit: (m['nit'] as String?) ?? '',
    licencia: (m['licencia'] as String?) ?? '',
  );
}

/// Estado de un contrato de afiliación.
abstract final class EstadoContrato {
  static const vigente = 'vigente';
  static const suspendido = 'suspendido';
}

/// Contrato de afiliación firmado por un negocio o un administrador. La
/// firma se guarda como trazos normalizados (0-1) para dibujarla igual en la
/// pantalla y en el PDF.
class Contrato {
  const Contrato({
    this.id,
    required this.cuenta,
    required this.usuarioId,
    required this.nombre,
    required this.ci,
    required this.telefono,
    required this.direccion,
    required this.rol,
    required this.version,
    required this.fecha,
    required this.firma,
    this.tienda = '',
    this.estado = EstadoContrato.vigente,
    this.huella = '',
  });

  final int? id;
  final String cuenta;
  final int usuarioId;
  final String nombre, ci, telefono, direccion, rol, version, tienda, estado;
  final DateTime fecha;
  final List<List<(double, double)>> firma;
  final String huella;

  bool get vigente => estado == EstadoContrato.vigente;

  /// Número correlativo que se imprime en el PDF.
  String get numero =>
      'AZ-${fecha.year}-${(id ?? 0).toString().padLeft(4, '0')}';

  /// Huella SHA-256 del contenido firmado: si alguien cambia un dato del
  /// contrato después de firmar, la huella ya no coincide.
  static String calcularHuella({
    required String cuenta,
    required String nombre,
    required String ci,
    required String telefono,
    required String rol,
    required String version,
    required DateTime fecha,
    required String firma,
  }) => sha256
      .convert(
        utf8.encode(
          [
            cuenta,
            nombre,
            ci,
            telefono,
            rol,
            version,
            fecha.toIso8601String(),
            firma,
          ].join('|'),
        ),
      )
      .toString();

  static String firmaATexto(List<List<(double, double)>> trazos) => jsonEncode([
    for (final t in trazos)
      [
        for (final (x, y) in t)
          [
            double.parse(x.toStringAsFixed(4)),
            double.parse(y.toStringAsFixed(4)),
          ],
      ],
  ]);

  static List<List<(double, double)>> firmaDesdeTexto(String s) {
    if (s.isEmpty) return const [];
    return [
      for (final t in jsonDecode(s) as List)
        [
          for (final p in t as List)
            (((p as List)[0] as num).toDouble(), (p[1] as num).toDouble()),
        ],
    ];
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'cuenta': cuenta,
    'usuarioId': usuarioId,
    'nombre': nombre,
    'ci': ci,
    'telefono': telefono,
    'direccion': direccion,
    'rol': rol,
    'version': version,
    'tienda': tienda,
    'fecha': fecha.toIso8601String(),
    'firma': firmaATexto(firma),
    'estado': estado,
    'huella': huella,
  };

  factory Contrato.fromMap(Map<String, Object?> m) => Contrato(
    id: m['id'] as int?,
    cuenta: m['cuenta'] as String,
    usuarioId: (m['usuarioId'] as int?) ?? 0,
    nombre: m['nombre'] as String,
    ci: m['ci'] as String,
    telefono: m['telefono'] as String,
    direccion: (m['direccion'] as String?) ?? '',
    rol: m['rol'] as String,
    version: m['version'] as String,
    tienda: (m['tienda'] as String?) ?? '',
    fecha: DateTime.parse(m['fecha'] as String),
    firma: firmaDesdeTexto((m['firma'] as String?) ?? ''),
    estado: (m['estado'] as String?) ?? EstadoContrato.vigente,
    huella: (m['huella'] as String?) ?? '',
  );

  Contrato conEstado(String nuevo) =>
      Contrato.fromMap({...toMap(), 'estado': nuevo});
}

/// Tipos de evento de la bitácora.
abstract final class TipoEvento {
  static const ingreso = 'ingreso';
  static const reporte = 'reporte';
  static const zona = 'zona';
  static const resena = 'resena';
  static const queja = 'queja';
  static const password = 'password';
  static const perfil = 'perfil';
  static const contrato = 'contrato';
  static const precio = 'precio';
  static const stock = 'stock';
  static const horario = 'horario';
  static const respuesta = 'respuesta';
  static const suspension = 'suspension';

  /// Cambios de un negocio que el administrador revisa.
  static const deTienda = {precio, stock, horario, respuesta};
}

/// Una línea de la bitácora: qué hizo una cuenta y cuándo. Los cambios de
/// una tienda (precio, stock, horario, respuestas) quedan registrados para
/// que el administrador pueda revisarlos (cláusula 5 del contrato).
class Evento {
  const Evento({
    this.id,
    required this.cuenta,
    required this.usuarioId,
    required this.tipo,
    required this.detalle,
    required this.fecha,
    this.puntoId,
    this.antes,
    this.despues,
  });

  final int? id;
  final String cuenta;
  final int usuarioId;
  final String tipo, detalle;
  final DateTime fecha;
  final int? puntoId;

  /// Valores numéricos del cambio (precio anterior y nuevo).
  final double? antes, despues;

  Map<String, Object?> toMap() => {
    'id': id,
    'cuenta': cuenta,
    'usuarioId': usuarioId,
    'tipo': tipo,
    'detalle': detalle,
    'fecha': fecha.toIso8601String(),
    'puntoId': puntoId,
    'antes': antes,
    'despues': despues,
  };

  factory Evento.fromMap(Map<String, Object?> m) => Evento(
    id: m['id'] as int?,
    cuenta: m['cuenta'] as String,
    usuarioId: (m['usuarioId'] as int?) ?? 0,
    tipo: m['tipo'] as String,
    detalle: m['detalle'] as String,
    fecha: DateTime.parse(m['fecha'] as String),
    puntoId: m['puntoId'] as int?,
    antes: (m['antes'] as num?)?.toDouble(),
    despues: (m['despues'] as num?)?.toDouble(),
  );
}

/// Nivel de vecino según los reportes y opiniones que aportó.
class NivelVecino {
  const NivelVecino(this.numero, this.nombre, this.desde, this.hasta);
  final int numero;
  final String nombre;
  final int desde;

  /// Puntos para el siguiente nivel (null en el último).
  final int? hasta;

  static const niveles = [
    NivelVecino(1, 'Nuevo', 0, 5),
    NivelVecino(2, 'Colaborador', 5, 15),
    NivelVecino(3, 'Vecino de confianza', 15, 40),
    NivelVecino(4, 'Guardián de la zona', 40, null),
  ];

  /// Un reporte vale 1 punto; una reseña o una queja, 1 punto más.
  static NivelVecino de(int puntos) =>
      niveles.lastWhere((n) => puntos >= n.desde);

  double progreso(int puntos) => hasta == null
      ? 1
      : ((puntos - desde) / (hasta! - desde)).clamp(0, 1).toDouble();

  NivelVecino? get siguiente =>
      numero < niveles.length ? niveles[numero] : null;
}

/// Motivo de una alerta de sospecha.
abstract final class MotivoAlerta {
  static const precio = 'Posible agio';
  static const cambios = 'Cambios seguidos';
}

/// Alerta que ve el administrador. No sanciona sola: el administrador
/// revisa el historial y decide.
class AlertaSospecha {
  const AlertaSospecha({
    required this.puntoId,
    required this.nombre,
    required this.motivo,
    required this.detalle,
    required this.fecha,
  });
  final int puntoId;
  final String nombre, motivo, detalle;
  final DateTime fecha;
}

/// Reglas de las alertas: subida de precio de más del 30 % en 24 horas o
/// 5 cambios de stock o más en 30 minutos.
List<AlertaSospecha> detectarAlertas(
  List<Evento> eventos,
  Map<int, String> nombres, {
  double subidaMaxima = .30,
  int cambiosMaximos = 5,
  Duration ventanaCambios = const Duration(minutes: 30),
}) {
  final alertas = <AlertaSospecha>[];
  final porPunto = <int, List<Evento>>{};
  for (final e in eventos.where((e) => e.puntoId != null)) {
    porPunto.putIfAbsent(e.puntoId!, () => []).add(e);
  }
  for (final MapEntry(key: id, value: lista) in porPunto.entries) {
    lista.sort((a, b) => a.fecha.compareTo(b.fecha));
    final nombre = nombres[id] ?? 'Punto $id';
    for (final e in lista.where((e) => e.tipo == TipoEvento.precio)) {
      final antes = e.antes, despues = e.despues;
      if (antes == null || despues == null || antes <= 0) continue;
      final subida = (despues - antes) / antes;
      if (subida > subidaMaxima) {
        alertas.add(
          AlertaSospecha(
            puntoId: id,
            nombre: nombre,
            motivo: MotivoAlerta.precio,
            detalle:
                'Subió el precio de Bs ${antes.toStringAsFixed(2)} a Bs ${despues.toStringAsFixed(2)} (+${(subida * 100).round()} %).',
            fecha: e.fecha,
          ),
        );
      }
    }
    final stock = lista.where((e) => e.tipo == TipoEvento.stock).toList();
    for (var i = 0; i + cambiosMaximos - 1 < stock.length; i++) {
      final fin = stock[i + cambiosMaximos - 1];
      if (fin.fecha.difference(stock[i].fecha) <= ventanaCambios) {
        final enVentana = stock
            .where(
              (e) =>
                  !e.fecha.isBefore(stock[i].fecha) &&
                  e.fecha.difference(stock[i].fecha) <= ventanaCambios,
            )
            .length;
        alertas.add(
          AlertaSospecha(
            puntoId: id,
            nombre: nombre,
            motivo: MotivoAlerta.cambios,
            detalle:
                'Cambió el stock $enVentana veces en ${ventanaCambios.inMinutes} minutos.',
            fecha: fin.fecha,
          ),
        );
        break;
      }
    }
  }
  alertas.sort((a, b) => b.fecha.compareTo(a.fecha));
  return alertas;
}
