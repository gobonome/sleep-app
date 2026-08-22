/// 睡眠中に検知したいびきイベント。音声クリップは端末内にのみ保存される。
class SnoreEvent {
  const SnoreEvent({
    this.id,
    required this.sleepRecordId,
    required this.timestamp,
    required this.filePath,
    required this.durationSeconds,
  });

  final int? id;

  /// 対応する睡眠記録の ID (外部キー)。
  final int sleepRecordId;

  /// 検知した時刻。
  final DateTime timestamp;

  /// 端末内に保存された .m4a クリップの絶対パス。
  final String filePath;

  /// クリップの長さ (秒)。
  final int durationSeconds;

  String get timeLabel =>
      '${timestamp.hour.toString().padLeft(2, '0')}:'
      '${timestamp.minute.toString().padLeft(2, '0')}';

  SnoreEvent copyWith({
    int? id,
    int? sleepRecordId,
    DateTime? timestamp,
    String? filePath,
    int? durationSeconds,
  }) {
    return SnoreEvent(
      id: id ?? this.id,
      sleepRecordId: sleepRecordId ?? this.sleepRecordId,
      timestamp: timestamp ?? this.timestamp,
      filePath: filePath ?? this.filePath,
      durationSeconds: durationSeconds ?? this.durationSeconds,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'sleep_record_id': sleepRecordId,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'file_path': filePath,
      'duration_seconds': durationSeconds,
    };
  }

  factory SnoreEvent.fromMap(Map<String, Object?> map) {
    return SnoreEvent(
      id: map['id'] as int?,
      sleepRecordId: map['sleep_record_id']! as int,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']! as int),
      filePath: map['file_path']! as String,
      durationSeconds: map['duration_seconds']! as int,
    );
  }
}
