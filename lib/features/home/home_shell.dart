import 'package:flutter/material.dart';

import '../alarm/alarm_screen.dart';
import '../analysis/analysis_screen.dart';
import '../meridian/meridian_clock_screen.dart';
import '../sleep_tracking/sleep_tracking_screen.dart';
import '../sounds/sounds_screen.dart';

/// ボトムナビゲーションを持つアプリの外枠。
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const List<Widget> _screens = <Widget>[
    SleepTrackingScreen(),
    AlarmScreen(),
    SoundsScreen(),
    AnalysisScreen(),
    MeridianClockScreen(),
  ];

  static const List<NavigationDestination> _destinations =
      <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.bedtime_outlined),
      selectedIcon: Icon(Icons.bedtime),
      label: '記録',
    ),
    NavigationDestination(
      icon: Icon(Icons.alarm_outlined),
      selectedIcon: Icon(Icons.alarm),
      label: 'アラーム',
    ),
    NavigationDestination(
      icon: Icon(Icons.music_note_outlined),
      selectedIcon: Icon(Icons.music_note),
      label: 'サウンド',
    ),
    NavigationDestination(
      icon: Icon(Icons.insights_outlined),
      selectedIcon: Icon(Icons.insights),
      label: '分析',
    ),
    NavigationDestination(
      icon: Icon(Icons.brightness_2_outlined),
      selectedIcon: Icon(Icons.brightness_2),
      label: '子午流注',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack でタブ切り替え時の状態を保持する。
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (int i) => setState(() => _index = i),
        destinations: _destinations,
      ),
    );
  }
}
