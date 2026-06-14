import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('sensor_logs.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE sensor_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        timestamp TEXT NOT NULL,
        temperature REAL NOT NULL,
        humidity REAL NOT NULL
      )
    ''');
  }

  Future<int> insertLog(double temperature, double humidity) async {
    final db = await instance.database;
    final timestamp = DateTime.now().toIso8601String().replaceAll('T', ' ').substring(0, 19);
    
    // Hapus data lama (> 30 hari) untuk menghemat memori HP sesuai tech spec
    await db.delete(
      'sensor_logs',
      where: "timestamp < datetime('now', '-30 days')",
    );

    return await db.insert('sensor_logs', {
      'timestamp': timestamp,
      'temperature': temperature,
      'humidity': humidity,
    });
  }

  Future<List<Map<String, dynamic>>> fetchLogs() async {
    final db = await instance.database;
    return await db.query('sensor_logs', orderBy: 'id DESC', limit: 50); // Batasi 50 data terakhir
  }
}