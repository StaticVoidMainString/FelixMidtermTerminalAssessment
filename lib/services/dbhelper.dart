import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await initDB();
    return _db!;
  }

  Future<Database> initDB() async {
    final path = join(await getDatabasesPath(), 'tasks.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE tasks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT,
            description TEXT,
            synced INTEGER
          )
        ''');
      },
    );
  }

  Future<void> insertTask(Map<String, dynamic> task) async {
    final database = await db;
    await database.insert('tasks', task);
  }

  Future<List<Map<String, dynamic>>> getTasks() async {
    final database = await db;
    return database.query('tasks');
  }

  Future<void> deleteTask(int taskId) async {
    final database = await db;
    await database.delete(
      'tasks',
      where: 'id = ?',
      whereArgs: [taskId],
    );
  }

  Future<void> updateTask(int taskId, Map<String, dynamic> task) async {
    final database = await db;
    await database.update(
      'tasks',
      task,
      where: 'id = ?',
      whereArgs: [taskId],
    );
  }
}