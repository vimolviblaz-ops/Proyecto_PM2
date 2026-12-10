// Capa de datos local de AbastoZona.
// Responsable: Alaitz Keyra Felipez Ledezma (modelo de datos, SQLite y zonas
// favoritas sin conexión).
//
// Esquema SQLite (versión 8):
//   puntos          catálogo local con coordenadas
//   favoritas       zonas guardadas para consultar sin conexión
//   reportes        historial de reportes (estado, detalles, comentario y foto)
//   usuarios        cuentas locales (PBKDF2-SHA256 + sal) con su rol
//   ajustes         clave/valor: sesión, tema, última sincronización
//   cola_reportes   reportes de Comunidad pendientes de enviar
//   cache_comunidad copia del catálogo de Comunidad para verlo sin señal
//   resenas         estrellas y comentario de los vecinos por punto
//   quejas          quejas formales y la respuesta del administrador
//   notificaciones  avisos por persona, para administradores o para todos
//   perfiles        datos personales, avisos y datos de la tienda por cuenta
//   contratos       contratos de afiliación firmados (negocio y admin)
//   bitacora        actividad de cada cuenta y cambios de cada tienda
//
// v6 añade los roles diferenciados: dueño y verificación de cada punto
// (puntos.propietarioId, puntos.verificado) y la respuesta del negocio y la
// moderación de cada reseña (resenas.respuesta, resenas.oculta).
//
// v7 añade «Mi cuenta» completa: perfiles, contratos firmados y bitácora.
//
// v8 añade la foto de evidencia de cada reporte (URL de Cloudinary).

import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../data/demo_data.dart';
import '../models/comunidad.dart';
import '../models/cuenta.dart';
import '../models/punto_distribucion.dart';
import '../models/reporte.dart';
import '../models/usuario.dart';

abstract class AbastoRepository {
  bool get persistente;
  Future<List<PuntoDistribucion>> cargarPuntos();
  Future<Set<String>> cargarFavoritas();
  Future<void> guardarFavorita(String zona, bool favorita);
  Future<void> reportar(
    int id,
    String estado,
    DateTime fecha, {
    DetalleReporte detalle = const DetalleReporte(),
    String autor = '',
  });
  Future<List<Reporte>> cargarReportes();
}

/// Alta, edición y retiro de puntos. Lo implementan el SQLite del
/// dispositivo (para el administrador local) y la API de Comunidad.
abstract interface class GestorPuntos {
  Future<PuntoDistribucion> guardarPunto(PuntoDistribucion punto);
  Future<void> eliminarPunto(int id);
}

/// Ubicación aproximada para un punto nuevo sin coordenadas: el centro de su
/// zona con un pequeño desplazamiento para que no se encimen en el mapa.
PuntoDistribucion conUbicacion(PuntoDistribucion p, int semilla) {
  if (p.tieneUbicacion) return p;
  final c = centrosZona[p.zona];
  if (c == null) return p;
  final d = ((semilla * 37) % 11 - 5) * .0012;
  final e = ((semilla * 53) % 9 - 4) * .0012;
  return p.copia()
    ..propietarioId = p.propietarioId
    ..latitud = c.$1 + d
    ..longitud = c.$2 + e;
}

/// Reporte que no se pudo enviar a Comunidad y espera conexión.
class ReportePendiente {
  const ReportePendiente({
    this.id,
    required this.puntoId,
    required this.estado,
    required this.fecha,
  });
  final int? id;
  final int puntoId;
  final String estado;
  final DateTime fecha;
}

/// Lo que guarda el dispositivo además del catálogo: cuentas locales,
/// ajustes, cola de reportes y caché de Comunidad.
abstract class AlmacenLocal {
  Future<Map<String, Object?>?> buscarUsuario(String email);
  Future<Map<String, Object?>?> usuarioPorId(int id);
  Future<int?> crearUsuario(Map<String, Object?> fila);
  Future<void> actualizarZonaUsuario(int id, String zona);
  Future<List<Map<String, Object?>>> listarUsuarios();
  Future<void> actualizarRolUsuario(int id, String rol);
  Future<String?> leerAjuste(String clave);
  Future<void> guardarAjuste(String clave, String? valor);
  Future<void> encolarReporte(ReportePendiente reporte);
  Future<List<ReportePendiente>> cargarCola();
  Future<void> quitarDeCola(int id);
  Future<void> guardarCache(List<PuntoDistribucion> puntos);
  Future<List<PuntoDistribucion>> leerCache();

  // Reseñas, quejas y notificaciones (se guardan en el dispositivo).
  Future<List<Resena>> cargarResenas();
  Future<int> guardarResena(Resena r);
  Future<List<Queja>> cargarQuejas();
  Future<int> guardarQueja(Queja q);
  Future<void> responderQueja(int id, String respuesta);
  Future<List<Notificacion>> cargarNotificaciones();
  Future<int> guardarNotificacion(Notificacion n);

  // Roles diferenciados (v6).
  /// Deja el punto a cargo de una cuenta de negocio (null lo libera).
  Future<void> asignarPropietario(int puntoId, int? usuarioId);
  Future<void> verificarPunto(int puntoId, bool verificado);
  Future<void> responderResena(int id, String respuesta);
  Future<void> ocultarResena(int id, bool oculta);

  // Mi cuenta (v7). La clave de cuenta es `l:<id>` (local) o `c:<id>`
  // (Comunidad).
  Future<String?> leerPerfil(String cuenta);
  Future<void> guardarPerfil(String cuenta, String datos);
  Future<int> guardarContrato(Contrato c);
  Future<List<Contrato>> cargarContratos();
  Future<void> cambiarEstadoContrato(int id, String estado);
  Future<int> registrarEvento(Evento e);

  /// Bitácora, la más reciente primero. Filtra por cuenta o por punto.
  Future<List<Evento>> cargarEventos({
    String? cuenta,
    int? puntoId,
    int limite = 300,
  });
  Future<void> actualizarCredenciales(int id, String hash, String sal);

  /// Borra la cuenta local con su perfil y su bitácora personal. Los
  /// contratos firmados se conservan como respaldo legal.
  Future<void> eliminarUsuario(int id);
}

void _validarZona(String zona) {
  if (!zonas.skip(1).contains(zona)) throw ArgumentError('Zona no válida');
}

void _validarEstado(String estado) {
  if (!estados.contains(estado)) throw ArgumentError('Estado no válido');
}

void _validarRol(String rol) {
  if (!Rol.todos.contains(rol)) throw ArgumentError('Rol no válido');
}

void _validarPunto(PuntoDistribucion p) {
  _validarZona(p.zona);
  _validarEstado(p.estado);
  if (!tipos.skip(1).contains(p.tipoInsumo)) {
    throw ArgumentError('Insumo no válido');
  }
  if (p.nombre.trim().length < 3) throw ArgumentError('Nombre no válido');
  if (p.precio < 0) throw ArgumentError('Precio no válido');
}

class SqliteAbastoRepository extends AbastoRepository
    implements AlmacenLocal, GestorPuntos {
  SqliteAbastoRepository({this.factory, this.databasePath});
  final DatabaseFactory? factory;
  final String? databasePath;
  Future<Database>? _database;
  static const version = 8;

  @override
  bool get persistente => true;

  Future<Database> get database async {
    try {
      return await (_database ??= _abrir());
    } catch (_) {
      _database = null;
      rethrow;
    }
  }

  Future<Database> _abrir() async {
    final dbFactory = factory ?? databaseFactory;
    final ruta =
        databasePath ??
        join(await dbFactory.getDatabasesPath(), 'abasto_zona.db');
    return dbFactory.openDatabase(
      ruta,
      options: OpenDatabaseOptions(
        version: version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) await _crearReportes(db, completa: false);
          if (oldVersion < 3) await _migrarV3(db);
          if (oldVersion < 4) await _migrarV4(db);
          if (oldVersion < 5) await _migrarV5(db, nueva: false);
          if (oldVersion < 6) await _migrarV6(db);
          if (oldVersion < 7) await _migrarV7(db);
          if (oldVersion < 8) await _migrarV8(db);
        },
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE puntos (id INTEGER PRIMARY KEY, nombre TEXT NOT NULL, zona TEXT NOT NULL, tipoInsumo TEXT NOT NULL, estado TEXT NOT NULL, precio REAL NOT NULL, horario TEXT NOT NULL, direccion TEXT NOT NULL, telefono TEXT NOT NULL, ultimaActualizacion TEXT NOT NULL, latitud REAL, longitud REAL)',
          );
          await db.execute('CREATE TABLE favoritas (zona TEXT PRIMARY KEY)');
          await _crearReportes(db, completa: true);
          await _crearTablasV3(db);
          await _migrarV4(db);
          await _migrarV5(db, nueva: true);
          await _migrarV6(db);
          await _migrarV7(db);
          await _migrarV8(db);
        },
      ),
    );
  }

  static Future<void> _crearReportes(
    DatabaseExecutor db, {
    required bool completa,
  }) => db.execute(
    'CREATE TABLE reportes (id INTEGER PRIMARY KEY AUTOINCREMENT, puntoId INTEGER NOT NULL, nombre TEXT NOT NULL, zona TEXT NOT NULL, estado TEXT NOT NULL, fecha TEXT NOT NULL'
    '${completa ? ", comentario TEXT NOT NULL DEFAULT '', detalles TEXT NOT NULL DEFAULT '', autor TEXT NOT NULL DEFAULT ''" : ''})',
  );

  static Future<void> _crearTablasV3(DatabaseExecutor db) async {
    await db.execute(
      'CREATE TABLE usuarios (id INTEGER PRIMARY KEY AUTOINCREMENT, nombre TEXT NOT NULL, email TEXT NOT NULL UNIQUE, hash TEXT NOT NULL, sal TEXT NOT NULL, zona TEXT NOT NULL, creado TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE ajustes (clave TEXT PRIMARY KEY, valor TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE cola_reportes (id INTEGER PRIMARY KEY AUTOINCREMENT, puntoId INTEGER NOT NULL, estado TEXT NOT NULL, fecha TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE cache_comunidad (id INTEGER PRIMARY KEY, datos TEXT NOT NULL)',
    );
  }

  /// v2 → v3: coordenadas, detalles del reporte y tablas nuevas, sin perder
  /// los datos que el usuario ya tenía.
  static Future<void> _migrarV3(DatabaseExecutor db) async {
    await db.execute('ALTER TABLE puntos ADD COLUMN latitud REAL');
    await db.execute('ALTER TABLE puntos ADD COLUMN longitud REAL');
    for (final col in ['comentario', 'detalles', 'autor']) {
      await db.execute(
        "ALTER TABLE reportes ADD COLUMN $col TEXT NOT NULL DEFAULT ''",
      );
    }
    await _crearTablasV3(db);
    for (final demo in crearDatosDemo()) {
      await db.update(
        'puntos',
        {'latitud': demo.latitud, 'longitud': demo.longitud},
        where: 'id = ? AND nombre = ?',
        whereArgs: [demo.id, demo.nombre],
      );
    }
  }

  /// v3 → v4: rol de cada cuenta local. Las cuentas existentes quedan como
  /// ciudadanas; el administrador de demostración se crea al iniciar.
  static Future<void> _migrarV4(DatabaseExecutor db) => db.execute(
    "ALTER TABLE usuarios ADD COLUMN rol TEXT NOT NULL DEFAULT 'ciudadano'",
  );

  /// v4 → v5: inventario por sección, más puntos de ejemplo, reseñas,
  /// quejas y notificaciones. Los puntos y datos existentes se conservan.
  static Future<void> _migrarV5(
    DatabaseExecutor db, {
    required bool nueva,
  }) async {
    await db.execute(
      "ALTER TABLE puntos ADD COLUMN inventario TEXT NOT NULL DEFAULT ''",
    );
    await db.execute(
      'CREATE TABLE resenas (id INTEGER PRIMARY KEY AUTOINCREMENT, puntoId INTEGER NOT NULL, autor TEXT NOT NULL, autorId INTEGER NOT NULL DEFAULT 0, estrellas INTEGER NOT NULL CHECK(estrellas BETWEEN 1 AND 5), comentario TEXT NOT NULL, fecha TEXT NOT NULL)',
    );
    await db.execute(
      "CREATE TABLE quejas (id INTEGER PRIMARY KEY AUTOINCREMENT, puntoId INTEGER NOT NULL, nombrePunto TEXT NOT NULL, autor TEXT NOT NULL, autorId INTEGER NOT NULL DEFAULT 0, motivo TEXT NOT NULL, detalle TEXT NOT NULL, fecha TEXT NOT NULL, respuesta TEXT NOT NULL DEFAULT '')",
    );
    await db.execute(
      'CREATE TABLE notificaciones (id INTEGER PRIMARY KEY AUTOINCREMENT, para TEXT NOT NULL, tipo TEXT NOT NULL, titulo TEXT NOT NULL, cuerpo TEXT NOT NULL, fecha TEXT NOT NULL, puntoId INTEGER, origenId INTEGER NOT NULL DEFAULT 0, leida INTEGER NOT NULL DEFAULT 0)',
    );
    final demo = crearDatosDemo();
    if (nueva) {
      for (final p in demo) {
        await db.insert('puntos', p.toMap());
      }
    } else {
      // Solo si el catálogo es el de ejemplo se suman los puntos nuevos de
      // ejemplo; un catálogo propio queda como estaba.
      var deEjemplo = 0;
      for (final p in demo.take(8)) {
        deEjemplo += await db.update(
          'puntos',
          {'inventario': PuntoDistribucion.inventarioATexto(p.inventario)},
          where: 'id = ? AND nombre = ?',
          whereArgs: [p.id, p.nombre],
        );
      }
      if (deEjemplo > 0) {
        for (final p in demo.skip(8)) {
          await db.insert(
            'puntos',
            p.toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      }
    }
    for (final r in crearResenasDemo()) {
      await db.insert(
        'resenas',
        r.toMap()
          ..remove('id')
          ..remove('respuesta')
          ..remove('oculta'),
      );
    }
    for (final q in crearQuejasDemo()) {
      await db.insert('quejas', q.toMap()..remove('id'));
    }
    for (final n in notificacionesDemo()) {
      await db.insert('notificaciones', n.toMap()..remove('id'));
    }
  }

  /// v5 → v6: dueño y verificación de cada punto; respuesta del negocio y
  /// moderación de cada reseña. Los puntos de ejemplo ya revisados quedan
  /// verificados; los demás esperan al administrador.
  static Future<void> _migrarV6(DatabaseExecutor db) async {
    await db.execute('ALTER TABLE puntos ADD COLUMN propietarioId INTEGER');
    await db.execute(
      'ALTER TABLE puntos ADD COLUMN verificado INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute(
      "ALTER TABLE resenas ADD COLUMN respuesta TEXT NOT NULL DEFAULT ''",
    );
    await db.execute(
      'ALTER TABLE resenas ADD COLUMN oculta INTEGER NOT NULL DEFAULT 0',
    );
    for (final p in crearDatosDemo().where((p) => p.verificado)) {
      await db.update(
        'puntos',
        {'verificado': 1},
        where: 'id = ? AND nombre = ?',
        whereArgs: [p.id, p.nombre],
      );
    }
  }

  /// v6 → v7: «Mi cuenta» completa. Solo se crean tablas nuevas, así que
  /// ningún dato anterior cambia.
  static Future<void> _migrarV7(DatabaseExecutor db) async {
    await db.execute(
      'CREATE TABLE perfiles (cuenta TEXT PRIMARY KEY, datos TEXT NOT NULL)',
    );
    await db.execute(
      "CREATE TABLE contratos (id INTEGER PRIMARY KEY AUTOINCREMENT, cuenta TEXT NOT NULL, usuarioId INTEGER NOT NULL, nombre TEXT NOT NULL, ci TEXT NOT NULL, telefono TEXT NOT NULL, direccion TEXT NOT NULL DEFAULT '', rol TEXT NOT NULL, version TEXT NOT NULL, tienda TEXT NOT NULL DEFAULT '', fecha TEXT NOT NULL, firma TEXT NOT NULL, estado TEXT NOT NULL DEFAULT 'vigente', huella TEXT NOT NULL)",
    );
    await db.execute(
      'CREATE TABLE bitacora (id INTEGER PRIMARY KEY AUTOINCREMENT, cuenta TEXT NOT NULL, usuarioId INTEGER NOT NULL, tipo TEXT NOT NULL, detalle TEXT NOT NULL, fecha TEXT NOT NULL, puntoId INTEGER, antes REAL, despues REAL)',
    );
    await db.execute('CREATE INDEX bitacora_cuenta ON bitacora(cuenta)');
    await db.execute('CREATE INDEX bitacora_punto ON bitacora(puntoId)');
  }

  /// v7 → v8: foto de evidencia (URL de Cloudinary) en cada reporte.
  static Future<void> _migrarV8(DatabaseExecutor db) => db.execute(
    "ALTER TABLE reportes ADD COLUMN foto TEXT NOT NULL DEFAULT ''",
  );

  // ------------------------------------------------------------ mi cuenta

  @override
  Future<String?> leerPerfil(String cuenta) async {
    final filas = await (await database).query(
      'perfiles',
      where: 'cuenta = ?',
      whereArgs: [cuenta],
    );
    return filas.isEmpty ? null : filas.single['datos'] as String;
  }

  @override
  Future<void> guardarPerfil(String cuenta, String datos) async {
    await (await database).insert('perfiles', {
      'cuenta': cuenta,
      'datos': datos,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<int> guardarContrato(Contrato c) async =>
      (await database).insert('contratos', c.toMap()..remove('id'));

  @override
  Future<List<Contrato>> cargarContratos() async =>
      (await (await database).query(
        'contratos',
        orderBy: 'id DESC',
      )).map(Contrato.fromMap).toList();

  @override
  Future<void> cambiarEstadoContrato(int id, String estado) async {
    await (await database).update(
      'contratos',
      {'estado': estado},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<int> registrarEvento(Evento e) async =>
      (await database).insert('bitacora', e.toMap()..remove('id'));

  @override
  Future<List<Evento>> cargarEventos({
    String? cuenta,
    int? puntoId,
    int limite = 300,
  }) async {
    final where = <String>[
      if (cuenta != null) 'cuenta = ?',
      if (puntoId != null) 'puntoId = ?',
    ];
    return (await (await database).query(
      'bitacora',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: [?cuenta, ?puntoId],
      orderBy: 'id DESC',
      limit: limite,
    )).map(Evento.fromMap).toList();
  }

  @override
  Future<void> actualizarCredenciales(int id, String hash, String sal) async {
    await (await database).update(
      'usuarios',
      {'hash': hash, 'sal': sal},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> eliminarUsuario(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('usuarios', where: 'id = ?', whereArgs: [id]);
      await txn.delete('perfiles', where: 'cuenta = ?', whereArgs: ['l:$id']);
      await txn.delete(
        'bitacora',
        where: 'cuenta = ? AND puntoId IS NULL',
        whereArgs: ['l:$id'],
      );
      await txn.update(
        'puntos',
        {'propietarioId': null},
        where: 'propietarioId = ?',
        whereArgs: [id],
      );
    });
  }

  // ------------------------------------------------- reseñas, quejas, avisos

  @override
  Future<void> asignarPropietario(int puntoId, int? usuarioId) async {
    await (await database).update(
      'puntos',
      {'propietarioId': usuarioId},
      where: 'id = ?',
      whereArgs: [puntoId],
    );
  }

  @override
  Future<void> verificarPunto(int puntoId, bool verificado) async {
    await (await database).update(
      'puntos',
      {'verificado': verificado ? 1 : 0},
      where: 'id = ?',
      whereArgs: [puntoId],
    );
  }

  @override
  Future<void> responderResena(int id, String respuesta) async {
    await (await database).update(
      'resenas',
      {'respuesta': respuesta.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> ocultarResena(int id, bool oculta) async {
    await (await database).update(
      'resenas',
      {'oculta': oculta ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<List<Resena>> cargarResenas() async => (await (await database).query(
    'resenas',
    orderBy: 'id DESC',
  )).map(Resena.fromMap).toList();

  @override
  Future<int> guardarResena(Resena r) async {
    if (r.estrellas < 1 || r.estrellas > 5) {
      throw ArgumentError('Elige de 1 a 5 estrellas');
    }
    return (await database).insert('resenas', r.toMap()..remove('id'));
  }

  @override
  Future<List<Queja>> cargarQuejas() async => (await (await database).query(
    'quejas',
    orderBy: 'id DESC',
  )).map(Queja.fromMap).toList();

  @override
  Future<int> guardarQueja(Queja q) async =>
      (await database).insert('quejas', q.toMap()..remove('id'));

  @override
  Future<void> responderQueja(int id, String respuesta) async {
    await (await database).update(
      'quejas',
      {'respuesta': respuesta.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<List<Notificacion>> cargarNotificaciones() async =>
      (await (await database).query(
        'notificaciones',
        orderBy: 'id DESC',
        limit: 200,
      )).map(Notificacion.fromMap).toList();

  @override
  Future<int> guardarNotificacion(Notificacion n) async =>
      (await database).insert('notificaciones', n.toMap()..remove('id'));

  // ---------------------------------------------------------------- catálogo

  @override
  Future<PuntoDistribucion> guardarPunto(PuntoDistribucion punto) async {
    _validarPunto(punto);
    final db = await database;
    final fila = punto.toMap()..remove('id');
    if (punto.id == null) {
      final id = await db.insert('puntos', fila);
      final conUbic = conUbicacion(punto, id);
      await db.update(
        'puntos',
        {'latitud': conUbic.latitud, 'longitud': conUbic.longitud},
        where: 'id = ?',
        whereArgs: [id],
      );
      return PuntoDistribucion.fromMap({...conUbic.toMap(), 'id': id});
    }
    final actual = await db.query(
      'puntos',
      where: 'id = ?',
      whereArgs: [punto.id],
    );
    if (actual.isEmpty) throw StateError('No se encontró el punto');
    final previo = PuntoDistribucion.fromMap(actual.single);
    final cambiado = punto.tieneUbicacion && punto.zona == previo.zona
        ? punto
        : (punto.zona == previo.zona
              ? (punto.copia()
                  ..latitud = previo.latitud
                  ..longitud = previo.longitud)
              : conUbicacion(
                  punto.copia()
                    ..latitud = null
                    ..longitud = null,
                  punto.id!,
                ));
    await db.update(
      'puntos',
      cambiado.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [punto.id],
    );
    return cambiado;
  }

  @override
  Future<void> eliminarPunto(int id) async {
    final n = await (await database).delete(
      'puntos',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (n != 1) throw StateError('No se encontró el punto');
  }

  @override
  Future<List<Reporte>> cargarReportes() async => (await (await database).query(
    'reportes',
    orderBy: 'id DESC',
  )).map(Reporte.fromMap).toList();

  @override
  Future<List<PuntoDistribucion>> cargarPuntos() async =>
      (await (await database).query(
        'puntos',
        orderBy: 'id',
      )).map(PuntoDistribucion.fromMap).toList();

  @override
  Future<Set<String>> cargarFavoritas() async =>
      (await (await database).query('favoritas'))
          .map((r) => r['zona'] as String)
          .toSet();

  @override
  Future<void> guardarFavorita(String zona, bool favorita) async {
    _validarZona(zona);
    final db = await database;
    if (favorita) {
      await db.insert('favoritas', {
        'zona': zona,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await db.delete('favoritas', where: 'zona = ?', whereArgs: [zona]);
    }
  }

  @override
  Future<void> reportar(
    int id,
    String estado,
    DateTime fecha, {
    DetalleReporte detalle = const DetalleReporte(),
    String autor = '',
  }) async {
    _validarEstado(estado);
    await (await database).transaction((txn) async {
      final puntos = await txn.query(
        'puntos',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (puntos.isEmpty) throw StateError('No se encontró el punto');
      final punto = PuntoDistribucion.fromMap(puntos.single);
      final count = await txn.update(
        'puntos',
        {'estado': estado, 'ultimaActualizacion': fecha.toIso8601String()},
        where: 'id = ?',
        whereArgs: [id],
      );
      if (count != 1) throw StateError('No se encontró el punto');
      await txn.insert(
        'reportes',
        Reporte(
          puntoId: id,
          nombre: punto.nombre,
          zona: punto.zona,
          estado: estado,
          fecha: fecha,
          comentario: detalle.comentario.trim(),
          detalles: detalle.detalles,
          autor: autor,
          foto: detalle.foto,
        ).toMap(),
      );
    });
  }

  // ------------------------------------------------------------ almacén local

  @override
  Future<Map<String, Object?>?> buscarUsuario(String email) async {
    final filas = await (await database).query(
      'usuarios',
      where: 'email = ?',
      whereArgs: [email],
    );
    return filas.isEmpty ? null : filas.single;
  }

  @override
  Future<Map<String, Object?>?> usuarioPorId(int id) async {
    final filas = await (await database).query(
      'usuarios',
      where: 'id = ?',
      whereArgs: [id],
    );
    return filas.isEmpty ? null : filas.single;
  }

  @override
  Future<int?> crearUsuario(Map<String, Object?> fila) async {
    final id = await (await database).insert(
      'usuarios',
      fila,
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    return id == 0 ? null : id;
  }

  @override
  Future<void> actualizarZonaUsuario(int id, String zona) async {
    _validarZona(zona);
    await (await database).update(
      'usuarios',
      {'zona': zona},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<List<Map<String, Object?>>> listarUsuarios() async =>
      (await database).query(
        'usuarios',
        columns: ['id', 'nombre', 'email', 'zona', 'rol', 'creado'],
        orderBy: 'id',
      );

  @override
  Future<void> actualizarRolUsuario(int id, String rol) async {
    _validarRol(rol);
    await (await database).update(
      'usuarios',
      {'rol': rol},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<String?> leerAjuste(String clave) async {
    final filas = await (await database).query(
      'ajustes',
      where: 'clave = ?',
      whereArgs: [clave],
    );
    return filas.isEmpty ? null : filas.single['valor'] as String;
  }

  @override
  Future<void> guardarAjuste(String clave, String? valor) async {
    final db = await database;
    if (valor == null) {
      await db.delete('ajustes', where: 'clave = ?', whereArgs: [clave]);
    } else {
      await db.insert('ajustes', {
        'clave': clave,
        'valor': valor,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  @override
  Future<void> encolarReporte(ReportePendiente reporte) async {
    _validarEstado(reporte.estado);
    await (await database).insert('cola_reportes', {
      'puntoId': reporte.puntoId,
      'estado': reporte.estado,
      'fecha': reporte.fecha.toIso8601String(),
    });
  }

  @override
  Future<List<ReportePendiente>> cargarCola() async =>
      (await (await database).query('cola_reportes', orderBy: 'id'))
          .map(
            (r) => ReportePendiente(
              id: r['id'] as int,
              puntoId: r['puntoId'] as int,
              estado: r['estado'] as String,
              fecha: DateTime.parse(r['fecha'] as String),
            ),
          )
          .toList();

  @override
  Future<void> quitarDeCola(int id) async => (await database).delete(
    'cola_reportes',
    where: 'id = ?',
    whereArgs: [id],
  );

  @override
  Future<void> guardarCache(List<PuntoDistribucion> puntos) async {
    await (await database).transaction((txn) async {
      await txn.delete('cache_comunidad');
      for (final p in puntos) {
        await txn.insert('cache_comunidad', {
          'id': p.id,
          'datos': jsonEncode({...p.toMap(), 'propietarioId': p.propietarioId}),
        });
      }
    });
  }

  @override
  Future<List<PuntoDistribucion>> leerCache() async =>
      (await (await database).query('cache_comunidad', orderBy: 'id'))
          .map(
            (r) => PuntoDistribucion.fromMap(
              jsonDecode(r['datos'] as String) as Map<String, dynamic>,
            ),
          )
          .toList();

  Future<void> close() async {
    if (_database != null) {
      await (await _database!).close();
      _database = null;
    }
  }
}

/// Repositorio en memoria para pruebas y vistas previas. Nunca simula
/// persistencia: al cerrar la app se pierde todo.
class MemoryAbastoRepository extends AbastoRepository
    implements AlmacenLocal, GestorPuntos {
  MemoryAbastoRepository({DateTime? demoDate})
    : _puntos = crearDatosDemo(ahora: demoDate) {
    for (final r in crearResenasDemo(ahora: demoDate)) {
      _resenas.add(Resena.fromMap({...r.toMap(), 'id': _resenas.length + 1}));
    }
    for (final q in crearQuejasDemo(ahora: demoDate)) {
      _quejas.add(Queja.fromMap({...q.toMap(), 'id': _quejas.length + 1}));
    }
    for (final n in notificacionesDemo(ahora: demoDate)) {
      _avisos.add(
        Notificacion.fromMap({...n.toMap(), 'id': _avisos.length + 1}),
      );
    }
  }
  final _resenas = <Resena>[];
  final _quejas = <Queja>[];
  final _avisos = <Notificacion>[];
  final _perfiles = <String, String>{};
  final _contratos = <Contrato>[];
  final _bitacora = <Evento>[];

  @override
  Future<String?> leerPerfil(String cuenta) async => _perfiles[cuenta];

  @override
  Future<void> guardarPerfil(String cuenta, String datos) async =>
      _perfiles[cuenta] = datos;

  @override
  Future<int> guardarContrato(Contrato c) async {
    final id = _contratos.length + 1;
    _contratos.add(Contrato.fromMap({...c.toMap(), 'id': id}));
    return id;
  }

  @override
  Future<List<Contrato>> cargarContratos() async =>
      List.of(_contratos.reversed);

  @override
  Future<void> cambiarEstadoContrato(int id, String estado) async {
    final i = _contratos.indexWhere((c) => c.id == id);
    if (i >= 0) _contratos[i] = _contratos[i].conEstado(estado);
  }

  @override
  Future<int> registrarEvento(Evento e) async {
    final id = _bitacora.length + 1;
    _bitacora.add(Evento.fromMap({...e.toMap(), 'id': id}));
    return id;
  }

  @override
  Future<List<Evento>> cargarEventos({
    String? cuenta,
    int? puntoId,
    int limite = 300,
  }) async => _bitacora.reversed
      .where(
        (e) =>
            (cuenta == null || e.cuenta == cuenta) &&
            (puntoId == null || e.puntoId == puntoId),
      )
      .take(limite)
      .toList();

  @override
  Future<void> actualizarCredenciales(int id, String hash, String sal) async {
    final u = await usuarioPorId(id);
    if (u != null) {
      u['hash'] = hash;
      u['sal'] = sal;
    }
  }

  @override
  Future<void> eliminarUsuario(int id) async {
    _usuarios.removeWhere((u) => u['id'] == id);
    _perfiles.remove('l:$id');
    _bitacora.removeWhere((e) => e.cuenta == 'l:$id' && e.puntoId == null);
    for (final p in _puntos.where((p) => p.propietarioId == id)) {
      p.propietarioId = null;
    }
  }

  @override
  Future<List<Resena>> cargarResenas() async => List.of(_resenas.reversed);

  @override
  Future<int> guardarResena(Resena r) async {
    if (r.estrellas < 1 || r.estrellas > 5) {
      throw ArgumentError('Elige de 1 a 5 estrellas');
    }
    final id = _resenas.length + 1;
    _resenas.add(Resena.fromMap({...r.toMap(), 'id': id}));
    return id;
  }

  @override
  Future<List<Queja>> cargarQuejas() async => List.of(_quejas.reversed);

  @override
  Future<int> guardarQueja(Queja q) async {
    final id = _quejas.length + 1;
    _quejas.add(Queja.fromMap({...q.toMap(), 'id': id}));
    return id;
  }

  @override
  Future<void> responderQueja(int id, String respuesta) async {
    final i = _quejas.indexWhere((q) => q.id == id);
    if (i >= 0) {
      _quejas[i] = Queja.fromMap({
        ..._quejas[i].toMap(),
        'respuesta': respuesta.trim(),
      });
    }
  }

  @override
  Future<void> asignarPropietario(int puntoId, int? usuarioId) async {
    for (final p in _puntos.where((p) => p.id == puntoId)) {
      p.propietarioId = usuarioId;
    }
  }

  @override
  Future<void> verificarPunto(int puntoId, bool verificado) async {
    for (final p in _puntos.where((p) => p.id == puntoId)) {
      p.verificado = verificado;
    }
  }

  void _cambiarResena(int id, Map<String, Object?> cambios) {
    final i = _resenas.indexWhere((r) => r.id == id);
    if (i >= 0) {
      _resenas[i] = Resena.fromMap({..._resenas[i].toMap(), ...cambios});
    }
  }

  @override
  Future<void> responderResena(int id, String respuesta) async =>
      _cambiarResena(id, {'respuesta': respuesta.trim()});

  @override
  Future<void> ocultarResena(int id, bool oculta) async =>
      _cambiarResena(id, {'oculta': oculta ? 1 : 0});

  @override
  Future<List<Notificacion>> cargarNotificaciones() async =>
      List.of(_avisos.reversed);

  @override
  Future<int> guardarNotificacion(Notificacion n) async {
    final id = _avisos.length + 1;
    _avisos.add(Notificacion.fromMap({...n.toMap(), 'id': id}));
    return id;
  }

  final List<PuntoDistribucion> _puntos;
  final _favoritas = <String>{};
  final _reportes = <Reporte>[];
  final _usuarios = <Map<String, Object?>>[];
  final _ajustes = <String, String>{};
  final _cola = <ReportePendiente>[];
  var _cache = <PuntoDistribucion>[];

  @override
  bool get persistente => false;

  @override
  Future<List<Reporte>> cargarReportes() async => List.of(_reportes.reversed);

  @override
  Future<List<PuntoDistribucion>> cargarPuntos() async =>
      _puntos.map((p) => p.copia()).toList();

  @override
  Future<Set<String>> cargarFavoritas() async => Set.of(_favoritas);

  @override
  Future<void> guardarFavorita(String zona, bool favorita) async {
    _validarZona(zona);
    favorita ? _favoritas.add(zona) : _favoritas.remove(zona);
  }

  @override
  Future<void> reportar(
    int id,
    String estado,
    DateTime fecha, {
    DetalleReporte detalle = const DetalleReporte(),
    String autor = '',
  }) async {
    _validarEstado(estado);
    final p = _puntos.where((p) => p.id == id).firstOrNull;
    if (p == null) throw StateError('No se encontró el punto');
    _reportes.add(
      Reporte(
        puntoId: id,
        nombre: p.nombre,
        zona: p.zona,
        estado: estado,
        fecha: fecha,
        comentario: detalle.comentario.trim(),
        detalles: detalle.detalles,
        autor: autor,
        foto: detalle.foto,
      ),
    );
    p.estado = estado;
    p.ultimaActualizacion = fecha.toIso8601String();
  }

  @override
  Future<Map<String, Object?>?> buscarUsuario(String email) async =>
      _usuarios.where((u) => u['email'] == email).firstOrNull;

  @override
  Future<Map<String, Object?>?> usuarioPorId(int id) async =>
      _usuarios.where((u) => u['id'] == id).firstOrNull;

  @override
  Future<int?> crearUsuario(Map<String, Object?> fila) async {
    if (await buscarUsuario(fila['email'] as String) != null) return null;
    final id = _usuarios.length + 1;
    _usuarios.add({'rol': Rol.ciudadano, ...fila, 'id': id});
    return id;
  }

  @override
  Future<void> actualizarZonaUsuario(int id, String zona) async {
    _validarZona(zona);
    final u = await usuarioPorId(id);
    if (u != null) u['zona'] = zona;
  }

  @override
  Future<List<Map<String, Object?>>> listarUsuarios() async => [
    for (final u in _usuarios)
      {
        for (final k in ['id', 'nombre', 'email', 'zona', 'rol', 'creado'])
          k: u[k],
      },
  ];

  @override
  Future<void> actualizarRolUsuario(int id, String rol) async {
    _validarRol(rol);
    final u = await usuarioPorId(id);
    if (u != null) u['rol'] = rol;
  }

  @override
  Future<PuntoDistribucion> guardarPunto(PuntoDistribucion punto) async {
    _validarPunto(punto);
    if (punto.id == null) {
      final id =
          _puntos.fold<int>(0, (m, p) => (p.id ?? 0) > m ? p.id! : m) + 1;
      final nuevo = conUbicacion(punto, id);
      _puntos.add(PuntoDistribucion.fromMap({...nuevo.toMap(), 'id': id}));
      return _puntos.last.copia();
    }
    final i = _puntos.indexWhere((p) => p.id == punto.id);
    if (i < 0) throw StateError('No se encontró el punto');
    final previo = _puntos[i];
    _puntos[i] = punto.zona == previo.zona
        ? (punto.copia()
            ..latitud = previo.latitud
            ..longitud = previo.longitud)
        : conUbicacion(
            punto.copia()
              ..latitud = null
              ..longitud = null,
            punto.id!,
          );
    // Dueño y verificación no se editan desde el formulario.
    _puntos[i]
      ..propietarioId = previo.propietarioId
      ..verificado = previo.verificado;
    return _puntos[i].copia();
  }

  @override
  Future<void> eliminarPunto(int id) async {
    final antes = _puntos.length;
    _puntos.removeWhere((p) => p.id == id);
    if (_puntos.length == antes) throw StateError('No se encontró el punto');
  }

  @override
  Future<String?> leerAjuste(String clave) async => _ajustes[clave];

  @override
  Future<void> guardarAjuste(String clave, String? valor) async =>
      valor == null ? _ajustes.remove(clave) : _ajustes[clave] = valor;

  @override
  Future<void> encolarReporte(ReportePendiente reporte) async => _cola.add(
    ReportePendiente(
      id: _cola.length + 1,
      puntoId: reporte.puntoId,
      estado: reporte.estado,
      fecha: reporte.fecha,
    ),
  );

  @override
  Future<List<ReportePendiente>> cargarCola() async => List.of(_cola);

  @override
  Future<void> quitarDeCola(int id) async =>
      _cola.removeWhere((r) => r.id == id);

  @override
  Future<void> guardarCache(List<PuntoDistribucion> puntos) async =>
      _cache = puntos.map((p) => p.copia()).toList();

  @override
  Future<List<PuntoDistribucion>> leerCache() async =>
      _cache.map((p) => p.copia()).toList();
}
