/// 一晩の睡眠記録。
class SleepRecord {
  const SleepRecord({
    this.id,
    required this.bedTime,
    required this.wakeTime,
    required this.quality,
    this.notes,
    required this.createdAt,
  });

  final int? id;
  final DateTime bedTime;
  final DateTime wakeTime;

  /// 睡眠の質 (1〜5)。
  final int quality;
  final String? notes;
  final DateTime createdAt;

  /// 就寝から起床までの分数。
  int get durationMinutes => wakeTime.difference(bedTime).inMinutes;

  double get durationHours => durationMinutes / 60.0;

  /// 「7時間30分」形式の表示文字列。
  String get durationLabel {
    final int total = durationMinutes;
    if (total <= 0) {
      return '0分';
    }
    final int hours = total ~/ 60;
    final int minutes = total % 60;
    if (hours == 0) {
      return '$minutes分';
    }
    if (minutes == 0) {
      return '$hours時間';
    }
    return '$hours時間$minutes分';
  }

  SleepRecord copyWith({
    int? id,
    DateTime? bedTime,
    DateTime? wakeTime,
    int? quality,
    String? notes,
    DateTime? createdAt,
  }) {
    return SleepRecord(
      id: id ?? this.id,
      bedTime: bedTime ?? this.bedTime,
      wakeTime: wakeTime ?? this.wakeTime,
      quality: quality ?? this.quality,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'bed_time': bedTime.millisecondsSinceEpoch,
      'wake_time': wakeTime.millisecondsSinceEpoch,
      'duration_minutes': durationMinutes,
      'quality': quality,
      'notes': notes,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory SleepRecord.fromMap(Map<String, Object?> map) {
    return SleepRecord(
      id: map['id'] as int?,
      bedTime: DateTime.fromMillisecondsSinceEpoch(map['bed_time']! as int),
      wakeTime: DateTime.fromMillisecondsSinceEpoch(map['wake_time']! as int),
      quality: map['quality']! as int,
      notes: map['notes'] as String?,
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(map['created_at']! as int),
    );
  }
}
