import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';

/// sqflite データベースのシングルトン。クラウド同期は行わず端末内で完結する。
class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  Database? _database;

  Future<Database> get database async {
    _database ??= await _open();
    return _database!;
  }

  Future<Database> _open() async {
    final String dbPath = await getDatabasesPath();
    final String fullPath = p.join(dbPath, AppConstants.databaseName);

    return openDatabase(
      fullPath,
      version: AppConstants.databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onConfigure(Database db) async {
    // snore_events -> sleep_records の外部キー制約を有効にする。
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.tableSleepRecords} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bed_time INTEGER NOT NULL,
        wake_time INTEGER NOT NULL,
        duration_minutes INTEGER NOT NULL,
        quality INTEGER NOT NULL,
        notes TEXT,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_sleep_records_bed_time
        ON ${AppConstants.tableSleepRecords} (bed_time DESC)
    ''');

    await db.execute('''
      CREATE TABLE ${AppConstants.tableAlarms} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        hour INTEGER NOT NULL,
        minute INTEGER NOT NULL,
        enabled INTEGER NOT NULL DEFAULT 1,
        repeat_days TEXT NOT NULL DEFAULT '',
        label TEXT NOT NULL DEFAULT 'アラーム',
        sound_id TEXT
      )
    ''');

    await _createSnoreEventsTable(db);
  }

  /// スキーマ変更時のマイグレーション。
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // v1 -> v2: いびき検知機能の追加。
    if (oldVersion < 2) {
      await _createSnoreEventsTable(db);
    }

    // 今後のバージョンはここに追記する。
    // if (oldVersion < 3) { ... }
  }

  Future<void> _createSnoreEventsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${AppConstants.tableSnoreEvents} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sleep_record_id INTEGER NOT NULL,
        timestamp INTEGER NOT NULL,
        file_path TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        FOREIGN KEY (sleep_record_id)
          REFERENCES ${AppConstants.tableSleepRecords} (id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_snore_events_record
        ON ${AppConstants.tableSnoreEvents} (sleep_record_id)
    ''');
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
