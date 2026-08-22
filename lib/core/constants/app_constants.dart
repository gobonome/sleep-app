/// アプリ全体で共有する定数。
class AppConstants {
  const AppConstants._();

  static const String appName = '眠りのリズム';
  static const String appTagline = '睡眠科学と子午流注で整える';

  static const String databaseName = 'sleep_app.db';
  static const int databaseVersion = 2;

  static const String tableSleepRecords = 'sleep_records';
  static const String tableAlarms = 'alarms';
  static const String tableSnoreEvents = 'snore_events';

  /// SharedPreferences のキー。
  static const String prefLastSoundId = 'last_sound_id';
  static const String prefAlarmEnabled = 'alarm_enabled';
  static const String prefSnoreDetectionEnabled = 'snore_detection_enabled';

  /// 子丑の刻 (23:00-03:00) — 子午流注における最重要の深睡眠帯。
  static const int idealSleepStartHour = 23;
  static const int idealSleepEndHour = 3;

  /// 子丑の刻の長さ (分)。
  static const int idealWindowMinutes = 4 * 60;

  /// 睡眠の質の範囲。
  static const int minQuality = 1;
  static const int maxQuality = 5;

  /// スリープタイマーの選択肢 (分)。null は「オフ」。
  static const List<int?> sleepTimerOptions = <int?>[15, 30, 60, null];

  /// 分析画面の集計期間。
  static const List<int> analysisRangeDays = <int>[7, 30];

  // --- いびき検知 ---

  /// 振幅ストリームのポーリング間隔。
  static const Duration snorePollInterval = Duration(milliseconds: 500);

  /// いびきと判定する音量のしきい値 (dBFS)。0 が最大、負の値ほど静か。
  static const double snoreAmplitudeThresholdDb = -22.0;

  /// しきい値を超え続けた場合にいびきと判定するまでの時間。
  static const Duration snoreSustainDuration = Duration(seconds: 2);

  /// 保存するいびきクリップの長さ。
  static const int snoreClipSeconds = 12;

  /// 連続検知を避けるためのクールダウン。
  static const Duration snoreCooldown = Duration(seconds: 45);

  /// いびきクリップの保存先ディレクトリ名。
  static const String snoreClipDirName = 'snore_clips';
}
