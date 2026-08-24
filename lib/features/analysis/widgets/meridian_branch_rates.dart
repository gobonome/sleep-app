import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../meridian/meridian_branch_stats.dart';

/// 十二支それぞれの刻について、期間内の平均カバー率を一覧表示するカード。
class MeridianBranchRates extends StatelessWidget {
  const MeridianBranchRates({super.key, required this.stats});

  final MeridianBranchStats stats;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '十二支ごとの睡眠カバー率',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'この期間、それぞれの刻に眠っていた割合です。',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7)),
            ),
            const SizedBox(height: 12),
            ...stats.rates.map(
              (MeridianBranchRate rate) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 28,
                      child: Text(
                        rate.period.branch,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: rate.period.isIdealSleepWindow
                              ? AppPalette.violetMuted
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 56,
                      child: Text(
                        rate.period.organ,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: rate.coverageRatio,
                          minHeight: 8,
                          backgroundColor:
                              theme.colorScheme.onSurface.withOpacity(0.10),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            rate.period.isIdealSleepWindow
                                ? AppPalette.violetMuted
                                : theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '${rate.coveragePercent}%',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
