import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../data/models/sleep_record.dart';

/// 起床時に入力する睡眠の質とメモ。
class SleepQualityResult {
  const SleepQualityResult({required this.quality, this.notes});

  final int quality;
  final String? notes;
}

/// 睡眠の質 (1〜5) とメモを入力するダイアログ。
Future<SleepQualityResult?> showSleepQualityDialog(BuildContext context) {
  return showDialog<SleepQualityResult>(
    context: context,
    builder: (_) => const _QualityDialog(),
  );
}

class _QualityDialog extends StatefulWidget {
  const _QualityDialog();

  @override
  State<_QualityDialog> createState() => _QualityDialogState();
}

class _QualityDialogState extends State<_QualityDialog> {
  int _quality = 3;
  final TextEditingController _notes = TextEditingController();

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('今朝の目覚めはいかがですか?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('睡眠の質', style: TextStyle(fontSize: 13)),
          const SizedBox(height: 4),
          QualitySelector(
            value: _quality,
            onChanged: (int v) => setState(() => _quality = v),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'メモ (任意)',
              hintText: '夢を見た、途中で目が覚めた など',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル')),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            SleepQualityResult(
              quality: _quality,
              notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
            ),
          ),
          child: const Text('記録する'),
        ),
      ],
    );
  }
}

/// 就寝・起床時刻を手入力するダイアログ。
Future<SleepRecord?> showManualEntryDialog(BuildContext context) {
  return showDialog<SleepRecord>(
    context: context,
    builder: (_) => const _ManualEntryDialog(),
  );
}

class _ManualEntryDialog extends StatefulWidget {
  const _ManualEntryDialog();

  @override
  State<_ManualEntryDialog> createState() => _ManualEntryDialogState();
}

class _ManualEntryDialogState extends State<_ManualEntryDialog> {
  late DateTime _bedTime;
  late DateTime _wakeTime;
  int _quality = 3;
  final TextEditingController _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    // 既定値: 前夜23時に就寝し、今朝7時に起床。
    _wakeTime = DateTime(now.year, now.month, now.day, 7);
    _bedTime = _wakeTime.subtract(const Duration(hours: 8));
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool isBedTime}) async {
    final DateTime initial = isBedTime ? _bedTime : _wakeTime;

    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      locale: const Locale('ja'),
    );
    if (date == null || !mounted) {
      return;
    }

    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) {
      return;
    }

    final DateTime picked =
        DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() {
      if (isBedTime) {
        _bedTime = picked;
      } else {
        _wakeTime = picked;
      }
    });
  }

  bool get _isValid => _wakeTime.isAfter(_bedTime);

  @override
  Widget build(BuildContext context) {
    final DateFormat fmt = DateFormat('M/d (E) HH:mm', 'ja');

    return AlertDialog(
      title: const Text('睡眠を手入力'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.bedtime_outlined),
              title: const Text('就寝', style: TextStyle(fontSize: 13)),
              subtitle: Text(fmt.format(_bedTime)),
              onTap: () => _pick(isBedTime: true),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.wb_sunny_outlined),
              title: const Text('起床', style: TextStyle(fontSize: 13)),
              subtitle: Text(fmt.format(_wakeTime)),
              onTap: () => _pick(isBedTime: false),
            ),
            if (!_isValid)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  '起床時刻は就寝時刻より後にしてください。',
                  style: TextStyle(
                      fontSize: 12, color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 8),
            const Text('睡眠の質', style: TextStyle(fontSize: 13)),
            QualitySelector(
              value: _quality,
              onChanged: (int v) => setState(() => _quality = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notes,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'メモ (任意)',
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
          onPressed: _isValid
              ? () => Navigator.pop(
                    context,
                    SleepRecord(
                      bedTime: _bedTime,
                      wakeTime: _wakeTime,
                      quality: _quality,
                      notes: _notes.text.trim().isEmpty
                          ? null
                          : _notes.text.trim(),
                      createdAt: DateTime.now(),
                    ),
                  )
              : null,
          child: const Text('保存'),
        ),
      ],
    );
  }
}

/// 星による 1〜5 の評価セレクタ。
class QualitySelector extends StatelessWidget {
  const QualitySelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(5, (int i) {
        final int star = i + 1;
        return IconButton(
          onPressed: () => onChanged(star),
          visualDensity: VisualDensity.compact,
          icon: Icon(
            star <= value ? Icons.star_rounded : Icons.star_outline_rounded,
            color: Theme.of(context).colorScheme.secondary,
          ),
        );
      }),
    );
  }
}
