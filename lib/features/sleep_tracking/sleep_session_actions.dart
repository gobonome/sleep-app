import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/sleep_providers.dart';
import 'widgets/sleep_entry_dialog.dart';

/// 就寝計測を終了し、質の入力ダイアログを経て記録を保存する共通処理。
/// 記録タブと子午流注タブの両方から呼び出される。
Future<void> stopSleepSessionAndSave(
    BuildContext context, WidgetRef ref) async {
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
