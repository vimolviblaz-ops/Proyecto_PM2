import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../data/demo_data.dart';
import '../models/punto_distribucion.dart';

abstract class AbastoRepository {
  bool get persistente;
  Future<List<PuntoDistribucion>> cargarPuntos();
  Future<Set<String>> cargarFavoritas();
  Future<void> guardarFavorita(String zona, bool favorita);
  Future<void> reportar(int id, String estado, DateTime fecha);
}

class SqliteAbastoRepository implements AbastoRepository {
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
        version: 1,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE puntos (id INTEGER PRIMARY KEY, nombre TEXT NOT NULL, zona TEXT NOT NULL, tipoInsumo TEXT NOT NULL, estado TEXT NOT NULL, precio REAL NOT NULL, horario TEXT NOT NULL, direccion TEXT NOT NULL, telefono TEXT NOT NULL, ultimaActualizacion TEXT NOT NULL)',
          );
          await db.execute('CREATE TABLE favoritas (zona TEXT PRIMARY KEY)');
          final batch = db.batch();
          for (final punto in crearDatosDemo()) {
            batch.insert('puntos', punto.toMap());
          }
          await batch.commit(noResult: true);
        },
      ),
    );
  }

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
    final count = await (await database).update(
      'puntos',
      {'estado': estado, 'ultimaActualizacion': fecha.toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (count != 1) {
      throw StateError('No se encontró el punto');
    }
  }

  Future<void> close() async {
    if (_database != null) {
      await (await _database!).close();
      _database = null;
    }
  }
}

/// Vista previa para plataformas sin el plugin móvil. Nunca simula persistencia.
class MemoryAbastoRepository implements AbastoRepository {
  MemoryAbastoRepository({DateTime? demoDate})
    : _puntos = crearDatosDemo(ahora: demoDate);
  final List<PuntoDistribucion> _puntos;
  final _favoritas = <String>{};
  @override
  bool get persistente => false;
  @override
  Future<List<PuntoDistribucion>> cargarPuntos() async =>
      _puntos.map((p) => PuntoDistribucion.fromMap(p.toMap())).toList();
  @override
  Future<Set<String>> cargarFavoritas() async => Set.of(_favoritas);
  @override
  Future<void> guardarFavorita(String zona, bool favorita) async {
    favorita ? _favoritas.add(zona) : _favoritas.remove(zona);
  }

  @override
  Future<void> reportar(int id, String estado, DateTime fecha) async {
    if (!estados.contains(estado)) {
      throw ArgumentError('Estado no válido');
    }
    final p = _puntos.firstWhere((p) => p.id == id);
    p.estado = estado;
    p.ultimaActualizacion = fecha.toIso8601String();
  }
}
