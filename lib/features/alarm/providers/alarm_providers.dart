import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/alarm_setting.dart';
import '../../../data/repositories/alarm_repository.dart';
import '../services/alarm_notification_service.dart';

final Provider<AlarmRepository> alarmRepositoryProvider =
    Provider<AlarmRepository>((Ref ref) => AlarmRepository());

final Provider<AlarmNotificationService> alarmNotificationServiceProvider =
    Provider<AlarmNotificationService>(
        (Ref ref) => AlarmNotificationService.instance);

/// 登録済みアラームの一覧。DB と通知スケジュールを同期して保持する。
final AsyncNotifierProvider<AlarmsNotifier, List<AlarmSetting>> alarmsProvider =
    AsyncNotifierProvider<AlarmsNotifier, List<AlarmSetting>>(
        AlarmsNotifier.new);

class AlarmsNotifier extends AsyncNotifier<List<AlarmSetting>> {
  @override
  Future<List<AlarmSetting>> build() async {
    final List<AlarmSetting> alarms =
        await ref.read(alarmRepositoryProvider).findAll();
    // 起動時に有効なアラームを再スケジュールする。
    await ref.read(alarmNotificationServiceProvider).rescheduleAll(
          alarms.where((AlarmSetting a) => a.enabled).toList(),
        );
    return alarms;
  }

  Future<void> add(AlarmSetting alarm) async {
    final int id = await ref.read(alarmRepositoryProvider).insert(alarm);
    final AlarmSetting saved = alarm.copyWith(id: id);
    if (saved.enabled) {
      await ref.read(alarmNotificationServiceProvider).schedule(saved);
    }
    await refresh();
  }

  Future<void> updateAlarm(AlarmSetting alarm) async {
    await ref.read(alarmRepositoryProvider).update(alarm);
    final AlarmNotificationService service =
        ref.read(alarmNotificationServiceProvider);
    if (alarm.enabled) {
      await service.schedule(alarm);
    } else {
      await service.cancel(alarm);
    }
    await refresh();
  }

  Future<void> toggle(AlarmSetting alarm, bool enabled) =>
      updateAlarm(alarm.copyWith(enabled: enabled));

  Future<void> remove(AlarmSetting alarm) async {
    if (alarm.id == null) {
      return;
    }
    await ref.read(alarmNotificationServiceProvider).cancel(alarm);
    await ref.read(alarmRepositoryProvider).delete(alarm.id!);
    await refresh();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(alarmRepositoryProvider).findAll(),
    );
  }
}
