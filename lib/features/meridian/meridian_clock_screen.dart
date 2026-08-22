import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/meridian_period.dart';
import 'meridian_data.dart';

/// 十二支の刻を円形に描き、現在の刻を強調表示する画面。
class MeridianClockScreen extends StatefulWidget {
  const MeridianClockScreen({super.key});

  @override
  State<MeridianClockScreen> createState() => _MeridianClockScreenState();
}

class _MeridianClockScreenState extends State<MeridianClockScreen> {
  late DateTime _now;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    // 分が変わるたびに現在の刻を更新する。
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final MeridianPeriod current = meridianPeriodAt(_now);

    return Scaffold(
      appBar: AppBar(title: const Text('子午流注')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: AspectRatio(
              aspectRatio: 1,
              child: CustomPaint(
                painter: _MeridianClockPainter(
                  periods: kMeridianPeriods,
                  currentBranch: current.branch,
                  scheme: theme.colorScheme,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text('いまは', style: theme.textTheme.bodySmall),
                      Text(
                        current.branchLabel,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      Text(
                        '${current.organ}・${current.meridian}',
                        style: theme.textTheme.bodyMedium,
                      ),
                      Text(
                        current.timeRangeLabel,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '${current.branchLabel} の養生',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(current.description,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(height: 1.6)),
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text('十二刻の一覧',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          ...kMeridianPeriods.map(
            (MeridianPeriod period) => _MeridianListTile(
              period: period,
              isCurrent: period.branch == current.branch,
            ),
          ),
        ],
      ),
    );
  }
}

class _MeridianListTile extends StatelessWidget {
  const _MeridianListTile({required this.period, required this.isCurrent});

  final MeridianPeriod period;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = period.isIdealSleepWindow
        ? AppPalette.violetMuted
        : theme.colorScheme.secondary;

    return Card(
      color: isCurrent
          ? theme.colorScheme.primary.withOpacity(0.16)
          : theme.cardTheme.color,
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: accent.withOpacity(0.22),
          child: Text(
            period.branch,
            style: TextStyle(color: accent, fontWeight: FontWeight.bold),
          ),
        ),
        title: Row(
          children: <Widget>[
            Text('${period.organ}・${period.meridian}'),
            if (period.isIdealSleepWindow) ...<Widget>[
              const SizedBox(width: 8),
              Icon(Icons.bedtime, size: 15, color: accent),
            ],
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${period.timeRangeLabel}\n${period.description}',
            style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
          ),
        ),
        isThreeLine: true,
      ),
    );
  }
}

/// 12 分割の円環を描き、現在の刻のセグメントを強調する。
class _MeridianClockPainter extends CustomPainter {
  _MeridianClockPainter({
    required this.periods,
    required this.currentBranch,
    required this.scheme,
  });

  final List<MeridianPeriod> periods;
  final String currentBranch;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 24;
    final double ringWidth = radius * 0.28;
    const double segment = 2 * math.pi / 12;

    for (int i = 0; i < periods.length; i++) {
      final MeridianPeriod period = periods[i];
      final bool isCurrent = period.branch == currentBranch;

      // 子の刻 (23時) を真上に置き、時計回りに配置する。
      final double startAngle = -math.pi / 2 + i * segment;

      final Paint paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isCurrent ? ringWidth * 1.15 : ringWidth
        ..color = isCurrent
            ? scheme.primary
            : period.isIdealSleepWindow
                ? AppPalette.violetMuted.withOpacity(0.45)
                : scheme.onSurface.withOpacity(0.12);

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - ringWidth / 2),
        startAngle + 0.012,
        segment - 0.024,
        false,
        paint,
      );

      _paintBranchLabel(
        canvas: canvas,
        center: center,
        radius: radius - ringWidth / 2,
        angle: startAngle + segment / 2,
        text: period.branch,
        isCurrent: isCurrent,
      );
    }
  }

  void _paintBranchLabel({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required double angle,
    required String text,
    required bool isCurrent,
  }) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: isCurrent ? 16 : 13,
          fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
          color: isCurrent ? scheme.onPrimary : scheme.onSurface,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final Offset position = Offset(
      center.dx + radius * math.cos(angle) - painter.width / 2,
      center.dy + radius * math.sin(angle) - painter.height / 2,
    );
    painter.paint(canvas, position);
  }

  @override
  bool shouldRepaint(_MeridianClockPainter oldDelegate) =>
      oldDelegate.currentBranch != currentBranch ||
      oldDelegate.scheme != scheme;
}
