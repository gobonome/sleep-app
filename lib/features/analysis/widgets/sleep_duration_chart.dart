import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../data/models/sleep_record.dart';

/// 睡眠時間の推移を示す棒グラフ。7 日表示では日付ラベルを密に出す。
class SleepDurationChart extends StatelessWidget {
  const SleepDurationChart({
    super.key,
    required this.records,
    required this.rangeDays,
  });

  /// 就寝時刻の昇順に並んだ記録。
  final List<SleepRecord> records;
  final int rangeDays;

  /// ラベルの間引き間隔。
  int get _labelStride => rangeDays <= 7 ? 1 : 5;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    if (records.isEmpty) {
      return SizedBox(
        height: 200,
        child: Center(
          child: Text('この期間の記録がありません。',
              style: theme.textTheme.bodySmall),
        ),
      );
    }

    final DateFormat labelFormat = DateFormat('M/d', 'ja');
    final double maxHours = records
        .map((SleepRecord r) => r.durationHours)
        .fold<double>(0, (double a, double b) => a > b ? a : b);
    final double maxY = (maxHours < 8 ? 9 : maxHours + 1).ceilToDouble();

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          minY: 0,
          alignment: BarChartAlignment.spaceAround,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (BarChartGroupData group, int groupIndex,
                  BarChartRodData rod, int rodIndex) {
                final SleepRecord record = records[group.x];
                return BarTooltipItem(
                  '${labelFormat.format(record.bedTime)}\n'
                  '${record.durationLabel}\n質: ${record.quality}/5',
                  TextStyle(
                      color: theme.colorScheme.onInverseSurface, fontSize: 12),
                );
              },
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 2,
            getDrawingHorizontalLine: (double value) => FlLine(
              color: theme.colorScheme.onSurface.withOpacity(0.08),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 2,
                reservedSize: 30,
                getTitlesWidget: (double value, TitleMeta meta) => Text(
                  '${value.toInt()}h',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                getTitlesWidget: (double value, TitleMeta meta) {
                  final int index = value.toInt();
                  if (index < 0 || index >= records.length) {
                    return const SizedBox.shrink();
                  }
                  if (index % _labelStride != 0) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      labelFormat.format(records[index].bedTime),
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 9),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List<BarChartGroupData>.generate(records.length, (int i) {
            final SleepRecord record = records[i];
            return BarChartGroupData(
              x: i,
              barRods: <BarChartRodData>[
                BarChartRodData(
                  toY: record.durationHours,
                  width: rangeDays <= 7 ? 18 : 6,
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4)),
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: <Color>[
                      theme.colorScheme.primary.withOpacity(0.55),
                      theme.colorScheme.primary,
                    ],
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
