import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../data/models/alarm_setting.dart';

/// flutter_local_notifications によるアラーム通知のスケジューリング。
///
/// 注意: これは通知ベースのアラームであり、ネイティブの AlarmManager を用いた
/// 鳴り続けるアラームではない。詳細は README の「既知の制限」を参照。
class AlarmNotificationService {
  AlarmNotificationService._internal();

  static final AlarmNotificationService instance =
      AlarmNotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const String _channelId = 'sleep_app_alarm';
  static const String _channelName = 'アラーム';
  static const String _channelDescription = '起床アラームの通知';

  /// タイムゾーンデータと通知プラグインを初期化する。
  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    tzdata.initializeTimeZones();
    // 端末のローカルタイムゾーンで通知をスケジュールする。
    tz.setLocalLocation(tz.local);

    const AndroidInitializationSettings android =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings darwin = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: false,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: darwin),
    );
    _initialized = true;
  }

  /// 通知権限をリクエストする (Android 13+ / iOS)。
  Future<bool> requestPermissions() async {
    await initialize();

    final AndroidFlutterLocalNotificationsPlugin? android =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      final bool? granted = await android.requestNotificationsPermission();
      // Android 12+ で正確なアラームを鳴らすには追加の権限が必要。
      await android.requestExactAlarmsPermission();
      return granted ?? false;
    }

    final IOSFlutterLocalNotificationsPlugin? ios =
        _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      final bool? granted =
          await ios.requestPermissions(alert: true, sound: true);
      return granted ?? false;
    }
    return false;
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.alarm,
          fullScreenIntent: true,
        ),
        iOS: DarwinNotificationDetails(
          interruptionLevel: InterruptionLevel.timeSensitive,
        ),
      );

  /// アラームをスケジュールする。繰り返し曜日がある場合は曜日ごとに登録する。
  Future<void> schedule(AlarmSetting alarm) async {
    if (alarm.id == null || !alarm.enabled) {
      return;
    }
    await initialize();
    await cancel(alarm);

    if (alarm.repeatDays.isEmpty) {
      await _plugin.zonedSchedule(
        _notificationId(alarm.id!, 0),
        alarm.label,
        '${alarm.timeLabel} — 起きる時間です',
        _nextInstance(alarm.hour, alarm.minute),
        _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      return;
    }

    for (final int weekday in alarm.repeatDays) {
      await _plugin.zonedSchedule(
        _notificationId(alarm.id!, weekday),
        alarm.label,
        '${alarm.timeLabel} — 起きる時間です',
        _nextInstanceOfWeekday(alarm.hour, alarm.minute, weekday),
        _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  /// このアラームに紐づくすべての通知をキャンセルする。
  Future<void> cancel(AlarmSetting alarm) async {
    if (alarm.id == null) {
      return;
    }
    await initialize();
    await _plugin.cancel(_notificationId(alarm.id!, 0));
    for (int weekday = 1; weekday <= 7; weekday++) {
      await _plugin.cancel(_notificationId(alarm.id!, weekday));
    }
  }

  Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }

  /// 登録済みのアラームをすべて再スケジュールする (起動時に呼ぶ)。
  Future<void> rescheduleAll(List<AlarmSetting> alarms) async {
    await cancelAll();
    for (final AlarmSetting alarm in alarms) {
      await schedule(alarm);
    }
  }

  /// アラーム ID と曜日から一意な通知 ID を作る。
  int _notificationId(int alarmId, int weekday) => alarmId * 10 + weekday;

  /// 次回の指定時刻 (今日の時刻を過ぎていれば翌日)。
  tz.TZDateTime _nextInstance(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduled = tz.TZDateTime(
        tz.local, now.year, now.month, now.day, hour, minute);
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  /// 次回の指定曜日・時刻。
  tz.TZDateTime _nextInstanceOfWeekday(int hour, int minute, int weekday) {
    tz.TZDateTime scheduled = _nextInstance(hour, minute);
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
