import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../db/database_helper.dart';
import '../models/alarm_setting.dart';

/// アラーム設定の CRUD。
class AlarmRepository {
  AlarmRepository({DatabaseHelper? helper})
      : _helper = helper ?? DatabaseHelper.instance;

  final DatabaseHelper _helper;

  Future<Database> get _db => _helper.database;

  Future<int> insert(AlarmSetting alarm) async {
    final Database db = await _db;
    return db.insert(AppConstants.tableAlarms, alarm.toMap());
  }

  Future<int> update(AlarmSetting alarm) async {
    if (alarm.id == null) {
      throw ArgumentError('更新には id が必要です。');
    }
    final Database db = await _db;
    return db.update(
      AppConstants.tableAlarms,
      alarm.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[alarm.id],
    );
  }

  Future<int> delete(int id) async {
    final Database db = await _db;
    return db.delete(
      AppConstants.tableAlarms,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<List<AlarmSetting>> findAll() async {
    final Database db = await _db;
    final List<Map<String, Object?>> rows = await db.query(
      AppConstants.tableAlarms,
      orderBy: 'hour ASC, minute ASC',
    );
    return rows.map(AlarmSetting.fromMap).toList();
  }

  Future<List<AlarmSetting>> findEnabled() async {
    final Database db = await _db;
    final List<Map<String, Object?>> rows = await db.query(
      AppConstants.tableAlarms,
      where: 'enabled = ?',
      whereArgs: <Object?>[1],
      orderBy: 'hour ASC, minute ASC',
    );
    return rows.map(AlarmSetting.fromMap).toList();
  }
}
