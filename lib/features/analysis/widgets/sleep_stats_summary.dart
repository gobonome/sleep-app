import 'package:flutter/material.dart';

import '../../../data/models/sleep_record.dart';
import '../../meridian/meridian_sleep_insight_widget.dart';

/// 期間内の睡眠記録から集計した統計値。
class SleepStats {
  const SleepStats({
    required this.count,
    required this.averageMinutes,
    required this.averageQuality,
    required this.averageBedMinutes,
    required this.averageWakeMinutes,
    required this.averageCoverage,
  });

  final int count;
  final double averageMinutes;
  final double averageQuality;

  /// 平均就寝時刻 (0時からの分。24時間で正規化済み)。
  final double averageBedMinutes;

  /// 平均起床時刻 (0時からの分)。
  final double averageWakeMinutes;

  /// 子丑の刻の平均カバー率 (0.0〜1.0)。
  final double averageCoverage;

  bool get isEmpty => count == 0;

  factory SleepStats.from(List<SleepRecord> records) {
    if (records.isEmpty) {
      return const SleepStats(
        count: 0,
        averageMinutes: 0,
        averageQuality: 0,
        averageBedMinutes: 0,
        averageWakeMinutes: 0,
        averageCoverage: 0,
      );
    }

    double durationSum = 0;
    double qualitySum = 0;
    double bedSum = 0;
    double wakeSum = 0;
    double coverageSum = 0;

    for (final SleepRecord r in records) {
      durationSum += r.durationMinutes;
      qualitySum += r.quality;

      // 深夜0〜12時の就寝は「前日の続き」として +24h 扱いにし、平均が正午側に
      // 引っ張られるのを防ぐ。
      final int bedMinutes = r.bedTime.hour * 60 + r.bedTime.minute;
      bedSum += bedMinutes < 12 * 60 ? bedMinutes + 24 * 60 : bedMinutes;

      wakeSum += r.wakeTime.hour * 60 + r.wakeTime.minute;
      coverageSum += MeridianSleepInsight.fromRecord(r).coverageRatio;
    }

    final int n = records.length;
    return SleepStats(
      count: n,
      averageMinutes: durationSum / n,
      averageQuality: qualitySum / n,
      averageBedMinutes: (bedSum / n) % (24 * 60),
      averageWakeMinutes: wakeSum / n,
      averageCoverage: coverageSum / n,
    );
  }

  static String formatClock(double minutesOfDay) {
    final int total = minutesOfDay.round() % (24 * 60);
    final int h = total ~/ 60;
    final int m = total % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  static String formatDuration(double minutes) {
    final int total = minutes.round();
    return '${total ~/ 60}時間${(total % 60).toString().padLeft(2, '0')}分';
  }
}

/// 統計値を 2x2 + カバー率で表示するカード群。
class SleepStatsSummary extends StatelessWidget {
  const SleepStatsSummary({super.key, required this.stats});

  final SleepStats stats;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    if (stats.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: _StatCard(
                icon: Icons.bedtime_outlined,
                label: '平均睡眠時間',
                value: SleepStats.formatDuration(stats.averageMinutes),
              ),
            ),
            Expanded(
              child: _StatCard(
                icon: Icons.star_rounded,
                label: '平均の質',
                value: '${stats.averageQuality.toStringAsFixed(1)} / 5',
              ),
            ),
          ],
        ),
        Row(
          children: <Widget>[
            Expanded(
              child: _StatCard(
                icon: Icons.nightlight_round,
                label: '平均就寝時刻',
                value: SleepStats.formatClock(stats.averageBedMinutes),
              ),
            ),
            Expanded(
              child: _StatCard(
                icon: Icons.wb_sunny_outlined,
                label: '平均起床時刻',
                value: SleepStats.formatClock(stats.averageWakeMinutes),
              ),
            ),
          ],
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(Icons.spa_outlined, size: 18),
                    const SizedBox(width: 8),
                    Text('子丑の刻の平均カバー率',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text(
                      '${(stats.averageCoverage * 100).round()}%',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: stats.averageCoverage,
                    minHeight: 8,
                    backgroundColor:
                        theme.colorScheme.onSurface.withOpacity(0.10),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${stats.count}件の記録の平均です。23時までに就寝すると、このカバー率は大きく改善します。',
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        child: Column(
          children: <Widget>[
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text(label, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
