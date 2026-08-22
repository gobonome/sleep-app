import 'dart:io';

import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../db/database_helper.dart';
import '../models/snore_event.dart';

/// いびきイベントの CRUD。音声クリップは端末内のみに保存される。
class SnoreRepository {
  SnoreRepository({DatabaseHelper? helper})
      : _helper = helper ?? DatabaseHelper.instance;

  final DatabaseHelper _helper;

  Future<Database> get _db => _helper.database;

  Future<int> insert(SnoreEvent event) async {
    final Database db = await _db;
    return db.insert(AppConstants.tableSnoreEvents, event.toMap());
  }

  Future<int> update(SnoreEvent event) async {
    if (event.id == null) {
      throw ArgumentError('更新には id が必要です。');
    }
    final Database db = await _db;
    return db.update(
      AppConstants.tableSnoreEvents,
      event.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[event.id],
    );
  }

  /// レコードと併せて保存済みの音声ファイルも削除する。
  Future<int> delete(int id) async {
    final Database db = await _db;
    final List<Map<String, Object?>> rows = await db.query(
      AppConstants.tableSnoreEvents,
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      await _deleteClipFile(SnoreEvent.fromMap(rows.first).filePath);
    }
    return db.delete(
      AppConstants.tableSnoreEvents,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<List<SnoreEvent>> findBySleepRecord(int sleepRecordId) async {
    final Database db = await _db;
    final List<Map<String, Object?>> rows = await db.query(
      AppConstants.tableSnoreEvents,
      where: 'sleep_record_id = ?',
      whereArgs: <Object?>[sleepRecordId],
      orderBy: 'timestamp ASC',
    );
    return rows.map(SnoreEvent.fromMap).toList();
  }

  Future<int> countBySleepRecord(int sleepRecordId) async {
    final Database db = await _db;
    final List<Map<String, Object?>> rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM ${AppConstants.tableSnoreEvents} '
      'WHERE sleep_record_id = ?',
      <Object?>[sleepRecordId],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  /// 睡眠記録に紐づくすべてのイベントとクリップを削除する。
  Future<int> deleteBySleepRecord(int sleepRecordId) async {
    final List<SnoreEvent> events = await findBySleepRecord(sleepRecordId);
    for (final SnoreEvent event in events) {
      await _deleteClipFile(event.filePath);
    }
    final Database db = await _db;
    return db.delete(
      AppConstants.tableSnoreEvents,
      where: 'sleep_record_id = ?',
      whereArgs: <Object?>[sleepRecordId],
    );
  }

  Future<void> _deleteClipFile(String path) async {
    try {
      final File file = File(path);
      if (file.existsSync()) {
        await file.delete();
      }
    } on FileSystemException {
      // ファイルが既に無い・削除できない場合も DB 側の削除は継続する。
    }
  }
}
