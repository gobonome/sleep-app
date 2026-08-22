import 'package:flutter/material.dart';

/// 曜日の日本語ラベル (1=月曜 … 7=日曜、DateTime.weekday に対応)。
const Map<int, String> kWeekdayLabels = <int, String>{
  1: '月',
  2: '火',
  3: '水',
  4: '木',
  5: '金',
  6: '土',
  7: '日',
};

/// アラーム設定。
class AlarmSetting {
  const AlarmSetting({
    this.id,
    required this.hour,
    required this.minute,
    required this.enabled,
    required this.repeatDays,
    required this.label,
    this.soundId,
  });

  final int? id;
  final int hour;
  final int minute;
  final bool enabled;

  /// 繰り返す曜日 (1=月 … 7=日)。空なら単発。
  final List<int> repeatDays;
  final String label;
  final String? soundId;

  TimeOfDay get time => TimeOfDay(hour: hour, minute: minute);

  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  String get repeatLabel {
    if (repeatDays.isEmpty) {
      return '一回のみ';
    }
    if (repeatDays.length == 7) {
      return '毎日';
    }
    final List<int> sorted = List<int>.from(repeatDays)..sort();
    return sorted.map((int d) => kWeekdayLabels[d] ?? '').join('・');
  }

  AlarmSetting copyWith({
    int? id,
    int? hour,
    int? minute,
    bool? enabled,
    List<int>? repeatDays,
    String? label,
    String? soundId,
  }) {
    return AlarmSetting(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      enabled: enabled ?? this.enabled,
      repeatDays: repeatDays ?? this.repeatDays,
      label: label ?? this.label,
      soundId: soundId ?? this.soundId,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'hour': hour,
      'minute': minute,
      'enabled': enabled ? 1 : 0,
      'repeat_days': repeatDays.join(','),
      'label': label,
      'sound_id': soundId,
    };
  }

  factory AlarmSetting.fromMap(Map<String, Object?> map) {
    final String raw = (map['repeat_days'] as String?) ?? '';
    final List<int> days = raw.isEmpty
        ? <int>[]
        : raw
            .split(',')
            .map((String s) => int.tryParse(s.trim()))
            .whereType<int>()
            .toList();

    return AlarmSetting(
      id: map['id'] as int?,
      hour: map['hour']! as int,
      minute: map['minute']! as int,
      enabled: (map['enabled']! as int) == 1,
      repeatDays: days,
      label: (map['label'] as String?) ?? 'アラーム',
      soundId: map['sound_id'] as String?,
    );
  }
}
