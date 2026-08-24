import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';

/// 再生できる環境音。[assetPath] のファイルは利用者が自分で用意する。
@immutable
class AmbientSound {
  const AmbientSound({
    required this.id,
    required this.label,
    required this.fileName,
    required this.icon,
  });

  final String id;
  final String label;
  final String fileName;

  /// アイコンを表す絵文字 (Material アイコン名に依存しない軽量表現)。
  final String icon;

  /// audioplayers の AssetSource は assets/ を基準にした相対パスを取る。
  String get assetPath => 'sounds/$fileName';
}

const List<AmbientSound> kAmbientSounds = <AmbientSound>[
  AmbientSound(id: 'rain', label: '雨音', fileName: 'rain.mp3', icon: '🌧'),
  AmbientSound(
      id: 'cat_purr', label: '猫のゴロゴロ', fileName: 'cat_purr.mp3', icon: '🐱'),
  AmbientSound(
      id: 'campfire',
      label: '焚火の音',
      fileName: 'campfire.mp3',
      icon: '🔥'),
  AmbientSound(
      id: 'singing_bowl',
      label: 'シンギングボウル',
      fileName: 'singing_bowl.mp3',
      icon: '🥣'),
];

/// 環境音のループ再生とスリープタイマーを管理する。
class SoundPlayerService {
  SoundPlayerService({AudioPlayer? player})
      : _player = player ?? AudioPlayer() {
    _player.setReleaseMode(ReleaseMode.loop);
  }

  final AudioPlayer _player;

  /// 再生中のサウンド ID。null なら停止中。
  final ValueNotifier<String?> playingId = ValueNotifier<String?>(null);

  /// スリープタイマーの残り時間。null ならタイマーなし。
  final ValueNotifier<Duration?> remaining = ValueNotifier<Duration?>(null);

  /// 選択中のタイマー長 (分)。null は「オフ」。
  final ValueNotifier<int?> timerMinutes = ValueNotifier<int?>(null);

  Timer? _countdown;

  /// 前回選択したサウンドを復元する。
  Future<String?> loadLastSoundId() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.prefLastSoundId);
  }

  /// 指定のサウンドをループ再生する。同じものを再度指定すると停止する。
  Future<void> toggle(AmbientSound sound) async {
    if (playingId.value == sound.id) {
      await stop();
      return;
    }
    await play(sound);
  }

  Future<void> play(AmbientSound sound) async {
    await _player.stop();
    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.play(AssetSource(sound.assetPath));
    playingId.value = sound.id;

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefLastSoundId, sound.id);

    _restartTimer();
  }

  Future<void> stop() async {
    await _player.stop();
    playingId.value = null;
    _cancelTimer();
  }

  /// スリープタイマーを設定する。null で無効化。再生中なら即座に再スタートする。
  void setTimer(int? minutes) {
    timerMinutes.value = minutes;
    if (playingId.value != null) {
      _restartTimer();
    } else {
      _cancelTimer();
    }
  }

  void _restartTimer() {
    _cancelTimer();
    final int? minutes = timerMinutes.value;
    if (minutes == null) {
      return;
    }

    remaining.value = Duration(minutes: minutes);
    _countdown = Timer.periodic(const Duration(seconds: 1), (Timer t) async {
      final Duration? left = remaining.value;
      if (left == null) {
        t.cancel();
        return;
      }
      final Duration next = left - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        t.cancel();
        remaining.value = null;
        await stop();
        return;
      }
      remaining.value = next;
    });
  }

  void _cancelTimer() {
    _countdown?.cancel();
    _countdown = null;
    remaining.value = null;
  }

  Future<void> dispose() async {
    _cancelTimer();
    await _player.dispose();
    playingId.dispose();
    remaining.dispose();
    timerMinutes.dispose();
  }
}
