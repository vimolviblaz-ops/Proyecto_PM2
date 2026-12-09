// Capa de datos local de AbastoZona.
// Responsable: Alaitz Keyra Felipez Ledezma (modelo de datos, SQLite y zonas
// favoritas sin conexión).
//
// Esquema SQLite (versión 3):
//   puntos          catálogo local con coordenadas
//   favoritas       zonas guardadas para consultar sin conexión
//   reportes        historial de reportes (estado, detalles y comentario)
//   usuarios        cuentas locales (contraseña con PBKDF2-SHA256 + sal)
//   ajustes         clave/valor: sesión, tema, última sincronización
//   cola_reportes   reportes de Comunidad pendientes de enviar
//   cache_comunidad copia del catálogo de Comunidad para verlo sin señal

import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../data/demo_data.dart';
import '../models/punto_distribucion.dart';
import '../models/reporte.dart';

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
  Future<String?> leerAjuste(String clave);
  Future<void> guardarAjuste(String clave, String? valor);
  Future<void> encolarReporte(ReportePendiente reporte);
  Future<List<ReportePendiente>> cargarCola();
  Future<void> quitarDeCola(int id);
  Future<void> guardarCache(List<PuntoDistribucion> puntos);
  Future<List<PuntoDistribucion>> leerCache();
}

void _validarZona(String zona) {
  if (!zonas.skip(1).contains(zona)) throw ArgumentError('Zona no válida');
}

void _validarEstado(String estado) {
  if (!estados.contains(estado)) throw ArgumentError('Estado no válido');
}

class SqliteAbastoRepository extends AbastoRepository implements AlmacenLocal {
  SqliteAbastoRepository({this.factory, this.databasePath});
  final DatabaseFactory? factory;
  final String? databasePath;
  Future<Database>? _database;
  static const version = 3;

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
        },
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE puntos (id INTEGER PRIMARY KEY, nombre TEXT NOT NULL, zona TEXT NOT NULL, tipoInsumo TEXT NOT NULL, estado TEXT NOT NULL, precio REAL NOT NULL, horario TEXT NOT NULL, direccion TEXT NOT NULL, telefono TEXT NOT NULL, ultimaActualizacion TEXT NOT NULL, latitud REAL, longitud REAL)',
          );
          await db.execute('CREATE TABLE favoritas (zona TEXT PRIMARY KEY)');
          await _crearReportes(db, completa: true);
          await _crearTablasV3(db);
          final batch = db.batch();
          for (final punto in crearDatosDemo()) {
            batch.insert('puntos', punto.toMap());
          }
          await batch.commit(noResult: true);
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

  // ---------------------------------------------------------------- catálogo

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
class MemoryAbastoRepository extends AbastoRepository implements AlmacenLocal {
  MemoryAbastoRepository({DateTime? demoDate})
    : _puntos = crearDatosDemo(ahora: demoDate);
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
    _usuarios.add({...fila, 'id': id});
    return id;
  }

  @override
  Future<void> actualizarZonaUsuario(int id, String zona) async {
    _validarZona(zona);
    final u = await usuarioPorId(id);
    if (u != null) u['zona'] = zona;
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
