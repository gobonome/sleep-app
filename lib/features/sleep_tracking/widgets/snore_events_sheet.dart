import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../../data/models/snore_event.dart';

/// 保存されたいびきクリップを一覧・再生するボトムシート。
class SnoreEventsSheet extends StatefulWidget {
  const SnoreEventsSheet({super.key, required this.events});

  final List<SnoreEvent> events;

  @override
  State<SnoreEventsSheet> createState() => _SnoreEventsSheetState();
}

class _SnoreEventsSheetState extends State<SnoreEventsSheet> {
  final AudioPlayer _player = AudioPlayer();
  int? _playingId;

  @override
  void initState() {
    super.initState();
    _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() => _playingId = null);
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle(SnoreEvent event) async {
    if (_playingId == event.id) {
      await _player.stop();
      setState(() => _playingId = null);
      return;
    }

    if (!File(event.filePath).existsSync()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('音声ファイルが見つかりませんでした。')),
        );
      }
      return;
    }

    await _player.stop();
    await _player.play(DeviceFileSource(event.filePath));
    setState(() => _playingId = event.id);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('いびきの記録 (${widget.events.length}件)',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
              '音声は端末内にのみ保存されています。',
              style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.7)),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.events.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (BuildContext context, int index) {
                  final SnoreEvent event = widget.events[index];
                  final bool isPlaying = _playingId == event.id;
                  return ListTile(
                    leading: Icon(
                      isPlaying
                          ? Icons.stop_circle_outlined
                          : Icons.play_circle_outline,
                      color: theme.colorScheme.primary,
                      size: 32,
                    ),
                    title: Text(event.timeLabel),
                    subtitle: Text('${event.durationSeconds}秒'),
                    onTap: () => _toggle(event),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
