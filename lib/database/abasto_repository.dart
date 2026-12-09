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
  Future<void> reportar(int id, String estado, DateTime fecha);
  Future<List<Reporte>> cargarReportes();
}

class SqliteAbastoRepository extends AbastoRepository {
  SqliteAbastoRepository({this.factory, this.databasePath});
  final DatabaseFactory? factory;
  final String? databasePath;
  Future<Database>? _database;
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
        version: 2,
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) await _crearReportes(db);
        },
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE puntos (id INTEGER PRIMARY KEY, nombre TEXT NOT NULL, zona TEXT NOT NULL, tipoInsumo TEXT NOT NULL, estado TEXT NOT NULL, precio REAL NOT NULL, horario TEXT NOT NULL, direccion TEXT NOT NULL, telefono TEXT NOT NULL, ultimaActualizacion TEXT NOT NULL)',
          );
          await db.execute('CREATE TABLE favoritas (zona TEXT PRIMARY KEY)');
          await _crearReportes(db);
          final batch = db.batch();
          for (final punto in crearDatosDemo()) {
            batch.insert('puntos', punto.toMap());
          }
          await batch.commit(noResult: true);
        },
      ),
    );
  }

  static Future<void> _crearReportes(DatabaseExecutor db) => db.execute(
    'CREATE TABLE reportes (id INTEGER PRIMARY KEY AUTOINCREMENT, puntoId INTEGER NOT NULL, nombre TEXT NOT NULL, zona TEXT NOT NULL, estado TEXT NOT NULL, fecha TEXT NOT NULL)',
  );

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
    if (!zonas.skip(1).contains(zona)) throw ArgumentError('Zona no válida');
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
  Future<void> reportar(int id, String estado, DateTime fecha) async {
    if (!estados.contains(estado)) {
      throw ArgumentError('Estado no válido');
    }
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
      if (count != 1) {
        throw StateError('No se encontró el punto');
      }
      await txn.insert(
        'reportes',
        Reporte(
          puntoId: id,
          nombre: punto.nombre,
          zona: punto.zona,
          estado: estado,
          fecha: fecha,
        ).toMap(),
      );
    });
  }

  Future<void> close() async {
    if (_database != null) {
      await (await _database!).close();
      _database = null;
    }
  }
}

/// Vista previa para plataformas sin el plugin móvil. Nunca simula persistencia.
class MemoryAbastoRepository extends AbastoRepository {
  MemoryAbastoRepository({DateTime? demoDate})
    : _puntos = crearDatosDemo(ahora: demoDate);
  final List<PuntoDistribucion> _puntos;
  final _favoritas = <String>{};
  final _reportes = <Reporte>[];
  @override
  Future<List<Reporte>> cargarReportes() async => List.of(_reportes.reversed);
  @override
  bool get persistente => false;
  @override
  Future<List<PuntoDistribucion>> cargarPuntos() async =>
      _puntos.map((p) => PuntoDistribucion.fromMap(p.toMap())).toList();
  @override
  Future<Set<String>> cargarFavoritas() async => Set.of(_favoritas);
  @override
  Future<void> guardarFavorita(String zona, bool favorita) async {
    if (!zonas.skip(1).contains(zona)) throw ArgumentError('Zona no válida');
    favorita ? _favoritas.add(zona) : _favoritas.remove(zona);
  }

  @override
  Future<void> reportar(int id, String estado, DateTime fecha) async {
    if (!estados.contains(estado)) {
      throw ArgumentError('Estado no válido');
    }
    final p = _puntos.firstWhere((p) => p.id == id);
    _reportes.add(
      Reporte(
        puntoId: id,
        nombre: p.nombre,
        zona: p.zona,
        estado: estado,
        fecha: fecha,
      ),
    );
    p.estado = estado;
    p.ultimaActualizacion = fecha.toIso8601String();
  }
}
