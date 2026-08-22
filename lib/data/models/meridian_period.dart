/// 子午流注における十二支の一刻 (2時間) を表す。
class MeridianPeriod {
  const MeridianPeriod({
    required this.branch,
    required this.startHour,
    required this.endHour,
    required this.organ,
    required this.meridian,
    required this.description,
    this.isIdealSleepWindow = false,
  });

  /// 十二支 (子・丑・寅 …)。
  final String branch;

  /// 開始時刻 (0-23)。
  final int startHour;

  /// 終了時刻 (0-23)。子の刻のように日をまたぐ場合 endHour < startHour となる。
  final int endHour;

  /// 対応する臓腑 (胆・肝 …)。
  final String organ;

  /// 経絡名 (胆経・肝経 …)。
  final String meridian;

  /// その刻の養生指針 (日本語一文)。
  final String description;

  /// 子の刻・丑の刻など、伝統的に最重要とされる深睡眠帯かどうか。
  final bool isIdealSleepWindow;

  String get branchLabel => '$branch の刻';

  String get timeRangeLabel =>
      '${startHour.toString().padLeft(2, '0')}:00–'
      '${endHour.toString().padLeft(2, '0')}:00';

  /// 日をまたぐ刻 (子の刻 23:00–01:00) かどうか。
  bool get wrapsMidnight => endHour <= startHour;

  /// 指定した「時」がこの刻に含まれるか。
  bool containsHour(int hour) {
    if (wrapsMidnight) {
      return hour >= startHour || hour < endHour;
    }
    return hour >= startHour && hour < endHour;
  }

  /// 指定した日時がこの刻に含まれるか。
  bool containsDateTime(DateTime time) => containsHour(time.hour);
}
