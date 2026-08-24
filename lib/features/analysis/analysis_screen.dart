import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/sleep_record.dart';
import '../meridian/meridian_branch_stats.dart';
import '../sleep_tracking/providers/sleep_providers.dart';
import 'widgets/meridian_branch_rates.dart';
import 'widgets/sleep_duration_chart.dart';
import 'widgets/sleep_stats_summary.dart';

/// 選択中の集計期間 (日数)。
final StateProvider<int> analysisRangeProvider =
    StateProvider<int>((Ref ref) => AppConstants.analysisRangeDays.first);

/// 睡眠の推移と統計を表示する画面。
class AnalysisScreen extends ConsumerWidget {
  const AnalysisScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int range = ref.watch(analysisRangeProvider);
    final AsyncValue<List<SleepRecord>> records =
        ref.watch(recentSleepRecordsProvider(range));

    return Scaffold(
      appBar: AppBar(title: const Text('分析')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SegmentedButton<int>(
              segments: AppConstants.analysisRangeDays
                  .map((int d) => ButtonSegment<int>(
                        value: d,
                        label: Text('直近$d日'),
                      ))
                  .toList(),
              selected: <int>{range},
              onSelectionChanged: (Set<int> selected) =>
                  ref.read(analysisRangeProvider.notifier).state =
                      selected.first,
            ),
          ),
          records.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (Object e, _) => Padding(
              padding: const EdgeInsets.all(24),
              child: Text('分析データの読み込みに失敗しました: $e'),
            ),
            data: (List<SleepRecord> list) {
              if (list.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                  child: Center(
                    child: Text(
                      'この期間の記録がまだありません。\n記録タブから睡眠を記録しましょう。',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              final SleepStats stats = SleepStats.from(list);
              final MeridianBranchStats branchStats =
                  MeridianBranchStats.from(list);
              return Column(
                children: <Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Padding(
                            padding: EdgeInsets.only(left: 8, bottom: 12),
                            child: Text('睡眠時間の推移',
                                style:
                                    TextStyle(fontWeight: FontWeight.w600)),
                          ),
                          SleepDurationChart(
                              records: list, rangeDays: range),
                        ],
                      ),
                    ),
                  ),
                  SleepStatsSummary(stats: stats),
                  MeridianBranchRates(stats: branchStats),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
