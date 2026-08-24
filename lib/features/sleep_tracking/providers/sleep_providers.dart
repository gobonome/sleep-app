import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/models/sleep_record.dart';
import '../../../data/models/snore_event.dart';
import '../../../data/repositories/sleep_repository.dart';
import '../../../data/repositories/snore_repository.dart';
import '../services/snore_detection_service.dart';

final Provider<SleepRepository> sleepRepositoryProvider =
    Provider<SleepRepository>((Ref ref) => SleepRepository());

final Provider<SnoreRepository> snoreRepositoryProvider =
    Provider<SnoreRepository>((Ref ref) => SnoreRepository());

final Provider<SnoreDetectionService> snoreDetectionServiceProvider =
    Provider<SnoreDetectionService>((Ref ref) {
  final SnoreDetectionService service = SnoreDetectionService();
  ref.onDispose(service.dispose);
  return service;
});

/// 睡眠記録の一覧 (新しい順)。
final AsyncNotifierProvider<SleepRecordsNotifier, List<SleepRecord>>
    sleepRecordsProvider =
    AsyncNotifierProvider<SleepRecordsNotifier, List<SleepRecord>>(
        SleepRecordsNotifier.new);

class SleepRecordsNotifier extends AsyncNotifier<List<SleepRecord>> {
  @override
  Future<List<SleepRecord>> build() {
    return ref.read(sleepRepositoryProvider).findAll(limit: 90);
  }

  Future<int> add(SleepRecord record) async {
    final int id = await ref.read(sleepRepositoryProvider).insert(record);
    await refresh();
    return id;
  }

  Future<void> updateRecord(SleepRecord record) async {
    await ref.read(sleepRepositoryProvider).update(record);
    await refresh();
  }

  /// 記録と、それに紐づくいびきクリップをまとめて削除する。
  Future<void> remove(int id) async {
    await ref.read(snoreRepositoryProvider).deleteBySleepRecord(id);
    await ref.read(sleepRepositoryProvider).delete(id);
    await refresh();
  }

  Future<void> refresh() async {
    state = const AsyncValue<List<SleepRecord>>.loading();
    state = await AsyncValue.guard(
      () => ref.read(sleepRepositoryProvider).findAll(limit: 90),
    );
  }
}

/// 分析画面用: 直近 N 日の記録。
final FutureProviderFamily<List<SleepRecord>, int> recentSleepRecordsProvider =
    FutureProvider.family<List<SleepRecord>, int>((Ref ref, int days) async {
  // 記録が追加されたら再計算されるように依存させる。
  ref.watch(sleepRecordsProvider);
  return ref.read(sleepRepositoryProvider).findRecent(days);
});

/// ある睡眠記録に紐づくいびきイベント。
final FutureProviderFamily<List<SnoreEvent>, int> snoreEventsProvider =
    FutureProvider.family<List<SnoreEvent>, int>((Ref ref, int recordId) {
  return ref.read(snoreRepositoryProvider).findBySleepRecord(recordId);
});

/// いびき検知のオン/オフ (SharedPreferences に永続化)。
final AsyncNotifierProvider<SnoreDetectionEnabledNotifier, bool>
    snoreDetectionEnabledProvider =
    AsyncNotifierProvider<SnoreDetectionEnabledNotifier, bool>(
        SnoreDetectionEnabledNotifier.new);

class SnoreDetectionEnabledNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(AppConstants.prefSnoreDetectionEnabled) ?? false;
  }

  Future<void> setEnabled(bool value) async {
    state = AsyncValue<bool>.data(value);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefSnoreDetectionEnabled, value);
  }
}

/// 計測中セッションの状態。
@immutable
class SleepSessionState {
  const SleepSessionState({this.startedAt, this.snoreMonitoring = false});

  /// 就寝ボタンを押した時刻。null なら計測していない。
  final DateTime? startedAt;

  /// このセッションでいびき検知が動作しているか。
  final bool snoreMonitoring;

  bool get isRunning => startedAt != null;

  Duration get elapsed => startedAt == null
      ? Duration.zero
      : DateTime.now().difference(startedAt!);
}

final NotifierProvider<SleepSessionNotifier, SleepSessionState>
    sleepSessionProvider =
    NotifierProvider<SleepSessionNotifier, SleepSessionState>(
        SleepSessionNotifier.new);

class SleepSessionNotifier extends Notifier<SleepSessionState> {
  @override
  SleepSessionState build() => const SleepSessionState();

  /// 計測を開始する。いびき検知が有効なら録音監視も起動する。
  ///
  /// マイク権限が拒否された場合は検知なしで計測のみ継続する。
  Future<bool> start() async {
    if (state.isRunning) {
      return state.snoreMonitoring;
    }

    final bool wantsSnore =
        ref.read(snoreDetectionEnabledProvider).value ?? false;

    bool monitoring = false;
    if (wantsSnore) {
      monitoring = await ref.read(snoreDetectionServiceProvider).start();
    }

    state = SleepSessionState(
      startedAt: DateTime.now(),
      snoreMonitoring: monitoring,
    );
    return monitoring;
  }

  /// 計測を終了し、睡眠記録といびきイベントを保存する。
  ///
  /// 保存された記録の ID を返す。計測中でなければ null。
  Future<int?> stopAndSave({required int quality, String? notes}) async {
    final DateTime? startedAt = state.startedAt;
    if (startedAt == null) {
      return null;
    }

    final DateTime wakeTime = DateTime.now();
    final SleepRecord record = SleepRecord(
      bedTime: startedAt,
      wakeTime: wakeTime,
      quality: quality,
      notes: notes,
      createdAt: DateTime.now(),
    );

    final int recordId =
        await ref.read(sleepRecordsProvider.notifier).add(record);

    if (state.snoreMonitoring) {
      final List<PendingSnoreClip> clips =
          await ref.read(snoreDetectionServiceProvider).stop();
      final SnoreRepository snoreRepo = ref.read(snoreRepositoryProvider);
      for (final PendingSnoreClip clip in clips) {
        await snoreRepo.insert(SnoreEvent(
          sleepRecordId: recordId,
          timestamp: clip.timestamp,
          filePath: clip.filePath,
          durationSeconds: clip.durationSeconds,
        ));
      }
      ref.invalidate(snoreEventsProvider(recordId));
    }

    state = const SleepSessionState();
    return recordId;
  }

  /// 記録を保存せずに計測を破棄する。
  Future<void> cancel() async {
    if (state.snoreMonitoring) {
      await ref.read(snoreDetectionServiceProvider).stop();
    }
    state = const SleepSessionState();
  }
}
