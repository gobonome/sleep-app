import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import 'services/sound_player_service.dart';

final Provider<SoundPlayerService> soundPlayerServiceProvider =
    Provider<SoundPlayerService>((Ref ref) {
  final SoundPlayerService service = SoundPlayerService();
  ref.onDispose(service.dispose);
  return service;
});

/// 環境音の一覧とスリープタイマーの設定画面。
class SoundsScreen extends ConsumerWidget {
  const SoundsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SoundPlayerService service = ref.watch(soundPlayerServiceProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('サウンド')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Text('環境音', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          ValueListenableBuilder<String?>(
            valueListenable: service.playingId,
            builder: (BuildContext context, String? playing, _) {
              return Column(
                children: kAmbientSounds
                    .map((AmbientSound sound) => _SoundTile(
                          sound: sound,
                          isPlaying: playing == sound.id,
                          onTap: () => _play(context, service, sound),
                        ))
                    .toList(),
              );
            },
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Text('スリープタイマー',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          _TimerPicker(service: service),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: Text(
              '※ 音源ファイルは同梱されていません。assets/sounds/ に自分で用意した '
              'mp3 を配置してください (詳細は README を参照)。',
              style: TextStyle(fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _play(BuildContext context, SoundPlayerService service,
      AmbientSound sound) async {
    try {
      await service.toggle(sound);
    } on Exception {
      // 音源ファイルが未配置の場合はここに来る。
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '${sound.label} を再生できませんでした。assets/sounds/${sound.fileName} '
                'が配置されているか確認してください。'),
          ),
        );
      }
    }
  }
}

class _SoundTile extends StatelessWidget {
  const _SoundTile({
    required this.sound,
    required this.isPlaying,
    required this.onTap,
  });

  final AmbientSound sound;
  final bool isPlaying;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      color: isPlaying
          ? theme.colorScheme.primary.withOpacity(0.16)
          : theme.cardTheme.color,
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: onTap,
        leading: Text(sound.icon, style: const TextStyle(fontSize: 28)),
        title: Text(sound.label),
        subtitle: Text(isPlaying ? 'ループ再生中' : 'タップで再生',
            style: theme.textTheme.bodySmall),
        trailing: Icon(
          isPlaying ? Icons.pause_circle_filled : Icons.play_circle_outline,
          size: 34,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

/// 15/30/60分/オフ を選ぶタイマーピッカー。
class _TimerPicker extends StatelessWidget {
  const _TimerPicker({required this.service});

  final SoundPlayerService service;

  String _label(int? minutes) => minutes == null ? 'オフ' : '$minutes分';

  String _formatRemaining(Duration d) {
    final String m = d.inMinutes.toString().padLeft(2, '0');
    final String s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ValueListenableBuilder<int?>(
              valueListenable: service.timerMinutes,
              builder: (BuildContext context, int? selected, _) {
                return Wrap(
                  spacing: 8,
                  children: AppConstants.sleepTimerOptions.map((int? option) {
                    return ChoiceChip(
                      label: Text(_label(option)),
                      selected: selected == option,
                      onSelected: (_) => service.setTimer(option),
                    );
                  }).toList(),
                );
              },
            ),
            ValueListenableBuilder<Duration?>(
              valueListenable: service.remaining,
              builder: (BuildContext context, Duration? left, _) {
                if (left == null) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    children: <Widget>[
                      const Icon(Icons.timer_outlined, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        '残り ${_formatRemaining(left)} で自動停止します',
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: AppPalette.teal,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
