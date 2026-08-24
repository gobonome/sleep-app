import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/alarm_setting.dart';
import 'providers/alarm_providers.dart';

/// アラームの一覧・追加・編集画面。
class AlarmScreen extends ConsumerWidget {
  const AlarmScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<AlarmSetting>> alarms = ref.watch(alarmsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('アラーム')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(context, ref, null),
        child: const Icon(Icons.add),
      ),
      body: alarms.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object e, _) =>
            Center(child: Text('アラームの読み込みに失敗しました: $e')),
        data: (List<AlarmSetting> list) {
          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'アラームがまだありません。\n右下の + から追加しましょう。',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.only(top: 8, bottom: 96),
            children: <Widget>[
              ...list.map((AlarmSetting a) => _AlarmTile(
                    alarm: a,
                    onTap: () => _edit(context, ref, a),
                  )),
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: Text(
                  '※ 通知ベースのアラームです。端末の集中モードやバッテリー最適化の影響を受ける場合があります。',
                  style: TextStyle(fontSize: 11),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _edit(
      BuildContext context, WidgetRef ref, AlarmSetting? existing) async {
    final AlarmSetting? result = await showDialog<AlarmSetting>(
      context: context,
      builder: (_) => _AlarmEditDialog(existing: existing),
    );
    if (result == null) {
      return;
    }

    // 新規登録時のみ通知権限をリクエストする。
    if (existing == null) {
      await ref.read(alarmNotificationServiceProvider).requestPermissions();
      await ref.read(alarmsProvider.notifier).add(result);
    } else {
      await ref.read(alarmsProvider.notifier).updateAlarm(result);
    }
  }
}

class _AlarmTile extends ConsumerWidget {
  const _AlarmTile({required this.alarm, required this.onTap});

  final AlarmSetting alarm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);

    return Card(
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: onTap,
        onLongPress: () => ref.read(alarmsProvider.notifier).remove(alarm),
        title: Text(
          alarm.timeLabel,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: alarm.enabled
                ? theme.colorScheme.onSurface
                : theme.colorScheme.onSurface.withOpacity(0.4),
          ),
        ),
        subtitle: Text('${alarm.label} ・ ${alarm.repeatLabel}',
            style: theme.textTheme.bodySmall),
        trailing: Switch(
          value: alarm.enabled,
          onChanged: (bool v) =>
              ref.read(alarmsProvider.notifier).toggle(alarm, v),
        ),
      ),
    );
  }
}

/// アラームの追加・編集ダイアログ。
class _AlarmEditDialog extends StatefulWidget {
  const _AlarmEditDialog({this.existing});

  final AlarmSetting? existing;

  @override
  State<_AlarmEditDialog> createState() => _AlarmEditDialogState();
}

class _AlarmEditDialogState extends State<_AlarmEditDialog> {
  late TimeOfDay _time;
  late Set<int> _repeatDays;
  late TextEditingController _label;

  @override
  void initState() {
    super.initState();
    final AlarmSetting? e = widget.existing;
    _time = e?.time ?? const TimeOfDay(hour: 7, minute: 0);
    _repeatDays = <int>{...?e?.repeatDays};
    _label = TextEditingController(text: e?.label ?? 'アラーム');
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked =
        await showTimePicker(context: context, initialTime: _time);
    if (picked != null) {
      setState(() => _time = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return AlertDialog(
      title: Text(widget.existing == null ? 'アラームを追加' : 'アラームを編集'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: TextButton(
                onPressed: _pickTime,
                child: Text(
                  '${_time.hour.toString().padLeft(2, '0')}:'
                  '${_time.minute.toString().padLeft(2, '0')}',
                  style: theme.textTheme.displaySmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text('繰り返し', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: kWeekdayLabels.entries.map((MapEntry<int, String> e) {
                final bool selected = _repeatDays.contains(e.key);
                return FilterChip(
                  label: Text(e.value),
                  selected: selected,
                  onSelected: (bool on) => setState(() {
                    if (on) {
                      _repeatDays.add(e.key);
                    } else {
                      _repeatDays.remove(e.key);
                    }
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _label,
              decoration: const InputDecoration(
                labelText: 'ラベル',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル')),
        FilledButton(
          onPressed: () {
            final AlarmSetting base = widget.existing ??
                const AlarmSetting(
                  hour: 7,
                  minute: 0,
                  enabled: true,
                  repeatDays: <int>[],
                  label: 'アラーム',
                );
            Navigator.pop(
              context,
              base.copyWith(
                hour: _time.hour,
                minute: _time.minute,
                repeatDays: _repeatDays.toList()..sort(),
                label: _label.text.trim().isEmpty
                    ? 'アラーム'
                    : _label.text.trim(),
                enabled: true,
              ),
            );
          },
          child: const Text('保存'),
        ),
      ],
    );
  }
}
