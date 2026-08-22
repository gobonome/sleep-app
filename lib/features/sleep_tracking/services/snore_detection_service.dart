import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../core/constants/app_constants.dart';

/// 睡眠記録の保存前に一時保持するいびきクリップ。
@immutable
class PendingSnoreClip {
  const PendingSnoreClip({
    required this.timestamp,
    required this.filePath,
    required this.durationSeconds,
  });

  final DateTime timestamp;
  final String filePath;
  final int durationSeconds;
}

/// いびき検知の実行状態。
enum SnoreMonitorStatus { idle, listening, capturing, permissionDenied, failed }

/// マイクの振幅を監視し、しきい値を一定時間超えたら短い音声クリップを保存する。
///
/// 録音データは端末内にのみ保存され、外部送信は一切行わない。
class SnoreDetectionService {
  SnoreDetectionService({AudioRecorder? recorder})
      : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  final ValueNotifier<SnoreMonitorStatus> status =
      ValueNotifier<SnoreMonitorStatus>(SnoreMonitorStatus.idle);

  /// 直近の音量 (dBFS)。UI のレベル表示に使う。
  final ValueNotifier<double> currentDb = ValueNotifier<double>(-60.0);

  /// 現在のセッションで検知した件数。
  final ValueNotifier<int> detectedCount = ValueNotifier<int>(0);

  final List<PendingSnoreClip> _clips = <PendingSnoreClip>[];

  StreamSubscription<Amplitude>? _amplitudeSub;
  DateTime? _aboveThresholdSince;
  DateTime? _cooldownUntil;
  String? _monitorPath;
  bool _isCapturing = false;
  bool _isActive = false;

  List<PendingSnoreClip> get clips => List<PendingSnoreClip>.unmodifiable(_clips);

  bool get isActive => _isActive;

  /// マイク権限を確認する。権限がなければ false。
  Future<bool> ensurePermission() => _recorder.hasPermission();

  /// 監視を開始する。権限が無い場合は false を返す。
  Future<bool> start() async {
    if (_isActive) {
      return true;
    }

    final bool granted = await ensurePermission();
    if (!granted) {
      status.value = SnoreMonitorStatus.permissionDenied;
      return false;
    }

    _isActive = true;
    _clips.clear();
    detectedCount.value = 0;
    _aboveThresholdSince = null;
    _cooldownUntil = null;

    try {
      await _startMonitoring();
    } on Exception {
      _isActive = false;
      status.value = SnoreMonitorStatus.failed;
      return false;
    }
    return true;
  }

  /// 監視を停止し、検知したクリップの一覧を返す。
  Future<List<PendingSnoreClip>> stop() async {
    if (!_isActive) {
      return clips;
    }
    _isActive = false;

    await _amplitudeSub?.cancel();
    _amplitudeSub = null;

    try {
      if (await _recorder.isRecording()) {
        await _recorder.stop();
      }
    } on Exception {
      // 停止に失敗しても収集済みのクリップは返す。
    }

    await _deleteMonitorFile();
    status.value = SnoreMonitorStatus.idle;
    return clips;
  }

  /// 監視用の録音を開始し、振幅の購読を張り直す。
  Future<void> _startMonitoring() async {
    _monitorPath = await _buildFilePath('monitor');
    await _recorder.start(_monitorConfig, path: _monitorPath!);

    _amplitudeSub = _recorder
        .onAmplitudeChanged(AppConstants.snorePollInterval)
        .listen(_onAmplitude, onError: (Object _) {
      status.value = SnoreMonitorStatus.failed;
    });

    status.value = SnoreMonitorStatus.listening;
  }

  void _onAmplitude(Amplitude amplitude) {
    if (!_isActive || _isCapturing) {
      return;
    }
    currentDb.value = amplitude.current;

    final DateTime now = DateTime.now();
    if (_cooldownUntil != null && now.isBefore(_cooldownUntil!)) {
      return;
    }

    if (amplitude.current < AppConstants.snoreAmplitudeThresholdDb) {
      _aboveThresholdSince = null;
      return;
    }

    _aboveThresholdSince ??= now;
    final Duration sustained = now.difference(_aboveThresholdSince!);
    if (sustained >= AppConstants.snoreSustainDuration) {
      _aboveThresholdSince = null;
      unawaited(_captureClip());
    }
  }

  /// 監視を一時停止して、いびきクリップを録音・保存する。
  Future<void> _captureClip() async {
    if (_isCapturing || !_isActive) {
      return;
    }
    _isCapturing = true;
    status.value = SnoreMonitorStatus.capturing;

    try {
      await _amplitudeSub?.cancel();
      _amplitudeSub = null;
      if (await _recorder.isRecording()) {
        await _recorder.stop();
      }
      await _deleteMonitorFile();

      final DateTime detectedAt = DateTime.now();
      final String clipPath = await _buildClipPath(detectedAt);
      await _recorder.start(_clipConfig, path: clipPath);

      await Future<void>.delayed(
        const Duration(seconds: AppConstants.snoreClipSeconds),
      );

      final String? saved = await _recorder.stop();
      if (saved != null && File(saved).existsSync()) {
        _clips.add(PendingSnoreClip(
          timestamp: detectedAt,
          filePath: saved,
          durationSeconds: AppConstants.snoreClipSeconds,
        ));
        detectedCount.value = _clips.length;
      }

      _cooldownUntil = DateTime.now().add(AppConstants.snoreCooldown);
    } on Exception {
      status.value = SnoreMonitorStatus.failed;
    } finally {
      _isCapturing = false;
      // セッションが続いている場合のみ監視を再開する。
      if (_isActive) {
        try {
          await _startMonitoring();
        } on Exception {
          status.value = SnoreMonitorStatus.failed;
        }
      }
    }
  }

  static const RecordConfig _monitorConfig = RecordConfig(
    encoder: AudioEncoder.aacLc,
    bitRate: 32000,
    sampleRate: 16000,
    numChannels: 1,
  );

  static const RecordConfig _clipConfig = RecordConfig(
    encoder: AudioEncoder.aacLc,
    bitRate: 64000,
    sampleRate: 22050,
    numChannels: 1,
  );

  Future<Directory> _clipDirectory() async {
    final Directory base = await getApplicationDocumentsDirectory();
    final Directory dir =
        Directory(p.join(base.path, AppConstants.snoreClipDirName));
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> _buildFilePath(String name) async {
    final Directory dir = await _clipDirectory();
    return p.join(dir.path, '$name.m4a');
  }

  Future<String> _buildClipPath(DateTime at) async {
    final Directory dir = await _clipDirectory();
    return p.join(dir.path, 'snore_${at.millisecondsSinceEpoch}.m4a');
  }

  Future<void> _deleteMonitorFile() async {
    final String? path = _monitorPath;
    if (path == null) {
      return;
    }
    try {
      final File file = File(path);
      if (file.existsSync()) {
        await file.delete();
      }
    } on FileSystemException {
      // 一時ファイルの削除失敗は無視して良い。
    }
    _monitorPath = null;
  }

  Future<void> dispose() async {
    await stop();
    await _recorder.dispose();
    status.dispose();
    currentDb.dispose();
    detectedCount.dispose();
  }
}
