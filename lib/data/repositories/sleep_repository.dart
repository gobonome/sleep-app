import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../db/database_helper.dart';
import '../models/sleep_record.dart';

/// 睡眠記録の CRUD。
class SleepRepository {
  SleepRepository({DatabaseHelper? helper})
      : _helper = helper ?? DatabaseHelper.instance;

  final DatabaseHelper _helper;

  Future<Database> get _db => _helper.database;

  Future<int> insert(SleepRecord record) async {
    final Database db = await _db;
    return db.insert(AppConstants.tableSleepRecords, record.toMap());
  }

  Future<int> update(SleepRecord record) async {
    if (record.id == null) {
      throw ArgumentError('更新には id が必要です。');
    }
    final Database db = await _db;
    return db.update(
      AppConstants.tableSleepRecords,
      record.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[record.id],
    );
  }

  Future<int> delete(int id) async {
    final Database db = await _db;
    return db.delete(
      AppConstants.tableSleepRecords,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<SleepRecord?> findById(int id) async {
    final Database db = await _db;
    final List<Map<String, Object?>> rows = await db.query(
      AppConstants.tableSleepRecords,
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return SleepRecord.fromMap(rows.first);
  }

  /// 新しい順に取得する。
  Future<List<SleepRecord>> findAll({int? limit}) async {
    final Database db = await _db;
    final List<Map<String, Object?>> rows = await db.query(
      AppConstants.tableSleepRecords,
      orderBy: 'bed_time DESC',
      limit: limit,
    );
    return rows.map(SleepRecord.fromMap).toList();
  }

  /// 直近 [days] 日以内に就寝した記録を取得する。
  Future<List<SleepRecord>> findRecent(int days) async {
    final Database db = await _db;
    final DateTime from = DateTime.now().subtract(Duration(days: days));
    final List<Map<String, Object?>> rows = await db.query(
      AppConstants.tableSleepRecords,
      where: 'bed_time >= ?',
      whereArgs: <Object?>[from.millisecondsSinceEpoch],
      orderBy: 'bed_time ASC',
    );
    return rows.map(SleepRecord.fromMap).toList();
  }
}
