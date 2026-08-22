import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/sleep_record.dart';
import 'providers/sleep_providers.dart';
import 'widgets/sleep_entry_dialog.dart';
import 'widgets/sleep_record_tile.dart';
import 'widgets/sleep_session_card.dart';

/// ホームタブ。就寝計測・手入力・最近の記録を表示する。
class SleepTrackingScreen extends ConsumerWidget {
  const SleepTrackingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<SleepRecord>> records =
        ref.watch(sleepRecordsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('記録'),
        actions: <Widget>[
          IconButton(
            tooltip: '手入力',
            onPressed: () => _addManually(context, ref),
            icon: const Icon(Icons.edit_calendar_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(sleepRecordsProvider.notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: <Widget>[
            SleepSessionCard(
              onStopRequested: () => _stopAndSave(context, ref),
            ),
            const _SnoreDetectionToggle(),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text('最近の記録',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            records.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (Object e, _) => Padding(
                padding: const EdgeInsets.all(24),
                child: Text('記録の読み込みに失敗しました: $e'),
              ),
              data: (List<SleepRecord> list) {
                if (list.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: 24, vertical: 40),
                    child: Center(
                      child: Text(
                        'まだ記録がありません。\n「就寝を記録する」から計測を始めましょう。',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return Column(
                  children: list
                      .map((SleepRecord r) => SleepRecordTile(record: r))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _stopAndSave(BuildContext context, WidgetRef ref) async {
    final SleepQualityResult? result = await showSleepQualityDialog(context);
    if (result == null) {
      return;
    }
    await ref.read(sleepSessionProvider.notifier).stopAndSave(
          quality: result.quality,
          notes: result.notes,
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('睡眠を記録しました。')),
      );
    }
  }

  Future<void> _addManually(BuildContext context, WidgetRef ref) async {
    final SleepRecord? record = await showManualEntryDialog(context);
    if (record == null) {
      return;
    }
    await ref.read(sleepRecordsProvider.notifier).add(record);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('記録を追加しました。')),
      );
    }
  }
}

/// いびき検知の有効・無効を切り替えるカード。
class _SnoreDetectionToggle extends ConsumerWidget {
  const _SnoreDetectionToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool enabled =
        ref.watch(snoreDetectionEnabledProvider).value ?? false;
    final bool isRunning = ref.watch(sleepSessionProvider).isRunning;

    return Card(
      child: SwitchListTile(
        value: enabled,
        // 計測中の切り替えは録音状態と矛盾するため無効化する。
        onChanged: isRunning
            ? null
            : (bool v) => ref
                .read(snoreDetectionEnabledProvider.notifier)
                .setEnabled(v),
        secondary: const Icon(Icons.mic_none),
        title: const Text('いびき検知'),
        subtitle: Text(
          isRunning
              ? '計測中は変更できません'
              : '計測中にマイクで音を監視し、いびきを検知したら短い音声を端末内に保存します。',
          style: const TextStyle(fontSize: 12),
        ),
      ),
    );
  }
}
