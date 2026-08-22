// 眠りのリズム — スモークテスト
//
// このテストは MyApp を pump して、ボトムナビゲーションを持つホーム画面が
// 例外を投げずに描画されることだけを確認します。
//
// ■ なぜ setUpAll でお膳立てが必要か
// このアプリは sqflite / shared_preferences / audioplayers /
// flutter_local_notifications / path_provider といったプラグインを使います。
// 素の `flutter test` はプラットフォームチャネルを持たないため、これらは
// そのままでは MissingPluginException になります。そこで:
//
//   1. sqflite は `sqflite_common_ffi` でデスクトップ用実装に差し替えます
//      (pubspec.yaml の dev_dependencies に追加済み)。Linux 環境では
//      別途 `sudo apt-get install libsqlite3-dev` が必要な場合があります。
//   2. shared_preferences は setMockInitialValues でメモリ実装にします。
//   3. 残りのプラグインは、ビルド時に触られるメソッドチャネルだけを
//      no-op でモックします (深いモックはしません)。
//
// 実機・シミュレータでの結合テストを書く場合は integration_test パッケージの
// 利用を検討してください。

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:sleep_app/features/home/home_shell.dart';
import 'package:sleep_app/main.dart';

/// ウィジェット構築時に触れられるプラグインのチャネルを no-op にする。
void _mockChannel(String name) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    MethodChannel(name),
    (MethodCall call) async => null,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // sqflite をデスクトップ (ffi) 実装に差し替える。
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await initializeDateFormatting('ja');

    _mockChannel('plugins.flutter.io/path_provider');
    _mockChannel('dexterous.com/flutter/local_notifications');
    _mockChannel('xyz.luanpotter.audioplayers/global');
  });

  testWidgets('ホームシェルが例外なく描画される', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: MyApp()));

    // 非同期プロバイダ (DB 読み込みなど) の初回解決を待つ。
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('5つのタブがすべて表示される', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pump(const Duration(milliseconds: 100));

    for (final String label in <String>[
      '記録',
      'アラーム',
      'サウンド',
      '分析',
      '子午流注',
    ]) {
      expect(find.text(label), findsWidgets, reason: '$label タブが見つかりません');
    }
  });
}
