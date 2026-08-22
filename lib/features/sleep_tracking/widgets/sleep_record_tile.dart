import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/models/sleep_record.dart';
import '../../../data/models/snore_event.dart';
import '../../meridian/meridian_sleep_insight_widget.dart';
import '../providers/sleep_providers.dart';
import 'snore_events_sheet.dart';

/// 一件の睡眠記録を表示するタイル。展開すると子午流注の分析といびき件数を表示する。
class SleepRecordTile extends ConsumerWidget {
  const SleepRecordTile({super.key, required this.record});

  final SleepRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final DateFormat dateFormat = DateFormat('M月d日(E)', 'ja');
    final DateFormat timeFormat = DateFormat('HH:mm', 'ja');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Row(
          children: <Widget>[
            Text(
              dateFormat.format(record.bedTime),
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            Text(
              record.durationLabel,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: <Widget>[
              Icon(Icons.bedtime_outlined,
                  size: 14, color: theme.colorScheme.onSurface),
              const SizedBox(width: 4),
              Text(timeFormat.format(record.bedTime),
                  style: theme.textTheme.bodySmall),
              const SizedBox(width: 12),
              Icon(Icons.wb_sunny_outlined,
                  size: 14, color: theme.colorScheme.onSurface),
              const SizedBox(width: 4),
              Text(timeFormat.format(record.wakeTime),
                  style: theme.textTheme.bodySmall),
              const SizedBox(width: 12),
              _QualityStars(quality: record.quality),
            ],
          ),
        ),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                MeridianSleepInsightWidget(record: record, compact: true),
                if (record.notes != null && record.notes!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('メモ: ${record.notes}',
                        style: theme.textTheme.bodySmall),
                  ),
                if (record.id != null) _SnoreSummary(recordId: record.id!),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: record.id == null
                        ? null
                        : () => _confirmDelete(context, ref, record.id!),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('削除'),
                    style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.error),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, int id) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('記録を削除しますか?'),
        content: const Text('この記録と、保存されているいびきの音声も削除されます。'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('キャンセル')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('削除')),
        ],
      ),
    );
    if (ok ?? false) {
      await ref.read(sleepRecordsProvider.notifier).remove(id);
    }
  }
}

/// いびき検知件数の要約。タップで再生シートを開く。
class _SnoreSummary extends ConsumerWidget {
  const _SnoreSummary({required this.recordId});

  final int recordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<SnoreEvent>> events =
        ref.watch(snoreEventsProvider(recordId));

    return events.maybeWhen(
      data: (List<SnoreEvent> list) {
        if (list.isEmpty) {
          return const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Row(
              children: <Widget>[
                Icon(Icons.volume_off_outlined, size: 16),
                SizedBox(width: 6),
                Text('いびきの検知はありません', style: TextStyle(fontSize: 12)),
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton.icon(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (_) => SnoreEventsSheet(events: list),
            ),
            icon: const Icon(Icons.graphic_eq, size: 18),
            label: Text('いびき ${list.length}件を再生'),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _QualityStars extends StatelessWidget {
  const _QualityStars({required this.quality});

  final int quality;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(
        5,
        (int i) => Icon(
          i < quality ? Icons.star_rounded : Icons.star_outline_rounded,
          size: 14,
          color: Theme.of(context).colorScheme.secondary,
        ),
      ),
    );
  }
}
