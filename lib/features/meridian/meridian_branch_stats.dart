import '../../data/models/meridian_period.dart';
import '../../data/models/sleep_record.dart';
import 'meridian_data.dart';

/// 十二支それぞれの刻 (2時間) について、期間内の睡眠記録の平均カバー率を表す。
class MeridianBranchRate {
  const MeridianBranchRate({required this.period, required this.coverageRatio});

  final MeridianPeriod period;

  /// 0.0〜1.0 の平均カバー率。
  final double coverageRatio;

  int get coveragePercent => (coverageRatio * 100).round();
}

/// 期間内の睡眠記録から、十二支それぞれの刻の平均カバー率を算出する。
class MeridianBranchStats {
  const MeridianBranchStats({required this.rates});

  /// kMeridianPeriods と同じ順序 (子→亥)。
  final List<MeridianBranchRate> rates;

  factory MeridianBranchStats.from(List<SleepRecord> records) {
    if (records.isEmpty) {
      return MeridianBranchStats(
        rates: kMeridianPeriods
            .map((MeridianPeriod p) =>
                MeridianBranchRate(period: p, coverageRatio: 0))
            .toList(),
      );
    }

    const int windowMinutes = 120;
    final List<MeridianBranchRate> rates = kMeridianPeriods.map(
      (MeridianPeriod period) {
        double ratioSum = 0;
        for (final SleepRecord record in records) {
          final int overlap = overlapMinutesWithDailyWindow(
            record.bedTime,
            record.wakeTime,
            windowStartHour: period.startHour,
            windowMinutes: windowMinutes,
          );
          ratioSum += overlap / windowMinutes;
        }
        return MeridianBranchRate(
          period: period,
          coverageRatio: (ratioSum / records.length).clamp(0.0, 1.0),
        );
      },
    ).toList();

    return MeridianBranchStats(rates: rates);
  }
}
