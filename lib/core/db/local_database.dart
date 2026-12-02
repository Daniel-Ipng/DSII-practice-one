import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dir = await getApplicationDocumentsDirectory();
    _db = await openDatabase(
      p.join(dir.path, 'asiste_unsaac.db'),
      version: 2,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE charlas_cache (
            id TEXT PRIMARY KEY,
            json TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE asistencias_cache (
            id TEXT PRIMARY KEY,
            json TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE sync_queue (
            id TEXT PRIMARY KEY,
            tipo TEXT NOT NULL,
            charla_id TEXT NOT NULL,
            estudiante_id TEXT NOT NULL,
            registrada_en TEXT NOT NULL,
            archivo_bytes BLOB,
            archivo_nombre TEXT,
            archivo_mime TEXT,
            qr_token TEXT,
            intentos INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE sync_queue ADD COLUMN qr_token TEXT');
        }
      },
    );
    return _db!;
  }

  Future<void> guardarCharla(String id, String json) async {
    final db = await database;
    await db.insert('charlas_cache', {
      'id': id,
      'json': json,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, String>> charlasCache() async {
    final db = await database;
    final rows = await db.query('charlas_cache');
    return {for (final r in rows) r['id'] as String: r['json'] as String};
  }

  Future<void> guardarAsistencia(String id, String json) async {
    final db = await database;
    await db.insert('asistencias_cache', {
      'id': id,
      'json': json,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<String>> asistenciasCache() async {
    final db = await database;
    final rows = await db.query('asistencias_cache', orderBy: 'json DESC');
    return rows.map((r) => r['json'] as String).toList();
  }

  Future<void> limpiarAsistenciasCache() async {
    final db = await database;
    await db.delete('asistencias_cache');
  }

  Future<void> encolar(Map<String, Object?> values) async {
    final db = await database;
    await db.insert(
      'sync_queue',
      values,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, Object?>>> cola() async {
    final db = await database;
    return db.query('sync_queue', orderBy: 'registrada_en ASC');
  }

  Future<List<Map<String, Object?>>> colaDeEstudiante(
    String estudianteId,
  ) async {
    final db = await database;
    return db.query(
      'sync_queue',
      where: 'estudiante_id = ?',
      whereArgs: [estudianteId],
      orderBy: 'registrada_en ASC',
    );
  }

  Future<void> eliminarCola(String id) async {
    final db = await database;
    await db.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> sumarIntento(String id) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE sync_queue SET intentos = intentos + 1 WHERE id = ?',
      [id],
    );
  }
}
