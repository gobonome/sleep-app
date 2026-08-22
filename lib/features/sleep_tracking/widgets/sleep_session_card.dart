import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../providers/sleep_providers.dart';
import '../services/snore_detection_service.dart';

/// 計測の開始・停止を行うメインカード。計測中は経過時間といびき検知状況を表示する。
class SleepSessionCard extends ConsumerStatefulWidget {
  const SleepSessionCard({super.key, required this.onStopRequested});

  /// 停止ボタン押下時に呼ばれる (質の入力ダイアログを出す)。
  final Future<void> Function() onStopRequested;

  @override
  ConsumerState<SleepSessionCard> createState() => _SleepSessionCardState();
}

class _SleepSessionCardState extends ConsumerState<SleepSessionCard> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && ref.read(sleepSessionProvider).isRunning) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _formatElapsed(Duration d) {
    final String h = d.inHours.toString().padLeft(2, '0');
    final String m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final String s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  Future<void> _start() async {
    final bool wantsSnore =
        ref.read(snoreDetectionEnabledProvider).value ?? false;
    final bool monitoring =
        await ref.read(sleepSessionProvider.notifier).start();

    if (!mounted) {
      return;
    }
    if (wantsSnore && !monitoring) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('マイクを使用できないため、いびき検知なしで計測します。'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SleepSessionState session = ref.watch(sleepSessionProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        child: Column(
          children: <Widget>[
            Text(
              session.isRunning ? '計測中' : 'おやすみの準備はできましたか?',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            if (session.isRunning)
              Text(
                _formatElapsed(session.elapsed),
                style: theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures()
                  ],
                ),
              )
            else
              Icon(Icons.nights_stay_outlined,
                  size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: session.isRunning
                  ? () => widget.onStopRequested()
                  : _start,
              icon: Icon(session.isRunning
                  ? Icons.stop_rounded
                  : Icons.play_arrow_rounded),
              label: Text(session.isRunning ? '起床して記録する' : '就寝を記録する'),
            ),
            if (session.snoreMonitoring) ...<Widget>[
              const SizedBox(height: 16),
              const _SnoreMonitorIndicator(),
            ],
          ],
        ),
      ),
    );
  }
}

/// 計測中のいびき検知状態を表示する小さなインジケータ。
class _SnoreMonitorIndicator extends ConsumerWidget {
  const _SnoreMonitorIndicator();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SnoreDetectionService service =
        ref.watch(snoreDetectionServiceProvider);
    final ThemeData theme = Theme.of(context);

    return ValueListenableBuilder<SnoreMonitorStatus>(
      valueListenable: service.status,
      builder: (BuildContext context, SnoreMonitorStatus status, _) {
        final bool capturing = status == SnoreMonitorStatus.capturing;
        return ValueListenableBuilder<int>(
          valueListenable: service.detectedCount,
          builder: (BuildContext context, int count, __) {
            return Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppPalette.violetMuted.withOpacity(0.16),
                borderRadius: BorderRadius.circular(AppTheme.chipRadius),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    capturing ? Icons.fiber_manual_record : Icons.mic_none,
                    size: 16,
                    color: capturing
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    capturing
                        ? 'いびきを録音中…'
                        : 'いびき検知中 ($count件)',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
