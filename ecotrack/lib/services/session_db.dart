import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class SessionDB {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  static Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'session.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE session (
            id INTEGER PRIMARY KEY,
            uid TEXT NOT NULL,
            email TEXT NOT NULL,
            role TEXT NOT NULL
          )
        ''');
      },
    );
  }

  static Future<void> saveSession({
    required String uid,
    required String email,
    required String role,
  }) async {
    final db = await database;
    await db.delete('session');
    await db.insert('session', {
      'id': 1,
      'uid': uid,
      'email': email,
      'role': role,
    });
  }

  static Future<Map<String, dynamic>?> getSession() async {
    try {
      final db = await database;
      final result = await db.query('session', limit: 1);
      if (result.isNotEmpty) return result.first;
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearSession() async {
    final db = await database;
    await db.delete('session');
  }
}