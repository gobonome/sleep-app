import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/sleep_record.dart';

/// 子丑の刻 (23:00–03:00) に対する睡眠のカバー率と助言。
class MeridianSleepInsight {
  const MeridianSleepInsight({
    required this.coveredMinutes,
    required this.coverageRatio,
    required this.bedTimeHour,
  });

  /// 子丑の刻と重なった分数。
  final int coveredMinutes;

  /// 0.0〜1.0 のカバー率。
  final double coverageRatio;

  /// 就寝時刻の「時」。助言の分岐に使う。
  final int bedTimeHour;

  int get coveragePercent => (coverageRatio * 100).round();

  /// 睡眠記録から子丑の刻のカバー率を算出する。
  factory MeridianSleepInsight.fromRecord(SleepRecord record) {
    final int overlap = _overlapWithIdealWindow(record.bedTime, record.wakeTime);
    final double ratio =
        (overlap / AppConstants.idealWindowMinutes).clamp(0.0, 1.0);
    return MeridianSleepInsight(
      coveredMinutes: overlap,
      coverageRatio: ratio,
      bedTimeHour: record.bedTime.hour,
    );
  }

  /// 睡眠区間と、日ごとに繰り返す 23:00–03:00 の窓との重なりを分単位で求める。
  static int _overlapWithIdealWindow(DateTime bedTime, DateTime wakeTime) {
    if (!wakeTime.isAfter(bedTime)) {
      return 0;
    }

    int total = 0;
    // 就寝日の前日から起床日まで、各日の 23:00 起点の窓を順に検査する。
    DateTime cursor = DateTime(bedTime.year, bedTime.month, bedTime.day)
        .subtract(const Duration(days: 1));
    final DateTime last = DateTime(wakeTime.year, wakeTime.month, wakeTime.day);

    while (!cursor.isAfter(last)) {
      final DateTime windowStart = DateTime(
        cursor.year,
        cursor.month,
        cursor.day,
        AppConstants.idealSleepStartHour,
      );
      final DateTime windowEnd = windowStart.add(
        const Duration(minutes: AppConstants.idealWindowMinutes),
      );

      final DateTime start =
          bedTime.isAfter(windowStart) ? bedTime : windowStart;
      final DateTime end = wakeTime.isBefore(windowEnd) ? wakeTime : windowEnd;

      if (end.isAfter(start)) {
        total += end.difference(start).inMinutes;
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return total;
  }

  /// カバー率と就寝時刻に応じた日本語の助言。
  String get advice {
    if (coverageRatio >= 0.95) {
      return '子丑の刻をほぼ完全に眠って過ごせています。肝胆の修復にとって理想的なリズムです。';
    }
    if (coverageRatio >= 0.75) {
      if (bedTimeHour >= 23 || bedTimeHour < 3) {
        return '良好です。あと少しだけ就寝を早めると、子の刻の始まりから深い眠りに入れます。';
      }
      return '良好です。この就寝リズムを保ちましょう。';
    }
    if (coverageRatio >= 0.4) {
      return '半分ほどカバーできています。理想は23時までの就寝です。就寝を30分ずつ早めてみましょう。';
    }
    if (coverageRatio > 0.0) {
      return '子丑の刻の大半を逃しています。肝の解毒が行われる時間帯なので、まずは日付が変わる前の就寝を目指しましょう。';
    }
    return '子丑の刻に眠れていません。子午流注では23時〜3時の睡眠が健康の要とされます。就寝時刻の見直しをおすすめします。';
  }

  /// カバー率に応じた表示色。
  Color get indicatorColor {
    if (coverageRatio >= 0.75) {
      return AppPalette.teal;
    }
    if (coverageRatio >= 0.4) {
      return AppPalette.starGold;
    }
    return AppPalette.rose;
  }
}

/// 睡眠記録を子丑の刻と照合して表示する、本アプリの中核ウィジェット。
class MeridianSleepInsightWidget extends StatelessWidget {
  const MeridianSleepInsightWidget({
    super.key,
    required this.record,
    this.compact = false,
  });

  final SleepRecord record;

  /// タイル内に埋め込む場合は true にして余白を詰める。
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final MeridianSleepInsight insight =
        MeridianSleepInsight.fromRecord(record);

    final Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(Icons.nightlight_round,
                size: 18, color: insight.indicatorColor),
            const SizedBox(width: 8),
            Text(
              '子丑の刻 (23:00–03:00)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              '${insight.coveragePercent}%',
              style: theme.textTheme.titleMedium?.copyWith(
                color: insight.indicatorColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: insight.coverageRatio,
            minHeight: 8,
            backgroundColor: theme.colorScheme.onSurface.withOpacity(0.10),
            valueColor:
                AlwaysStoppedAnimation<Color>(insight.indicatorColor),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '子丑の刻を${insight.coveragePercent}%カバーしています'
          '（${insight.coveredMinutes}分 / 240分）。',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 4),
        Text(
          insight.advice,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.75),
            height: 1.5,
          ),
        ),
      ],
    );

    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: content,
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: content,
      ),
    );
  }
}
