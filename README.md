# 眠りのリズム (Nemuri no Rhythm)

現代の睡眠科学と、中医学の **子午流注 (しごるちゅう)** 理論を組み合わせた
睡眠トラッキングアプリです。記録はすべて端末内の SQLite に保存され、
クラウド同期やアカウント登録は一切ありません。

対応プラットフォーム: **Android / iOS**

---

## 1. できること

### 5つの機能

| タブ | 機能 | 説明 |
|---|---|---|
| **記録** | 睡眠トラッキング | ワンタップで就寝・起床を計測。手入力にも対応し、睡眠の質 (1〜5) とメモを残せます。 |
| **アラーム** | 起床アラーム | 時刻・繰り返し曜日・ラベルを設定。通知としてスケジュールされます。 |
| **サウンド** | 環境音の再生 | 雨音・波の音・ホワイトノイズ・森の音をループ再生。15/30/60分のスリープタイマー付き。 |
| **分析** | 睡眠の可視化 | 直近7日/30日の睡眠時間グラフ、平均睡眠時間・平均の質・平均就寝/起床時刻を表示。 |
| **子午流注** | 経絡時計 | 十二支の刻を円形時計で表示し、現在の刻と養生法をリアルタイムに示します。 |

さらに、記録タブでは **いびき検知** (後述) を任意で有効にできます。

### 子午流注とは

子午流注は、**一日を2時間ずつ12の「刻 (こく)」に分け、それぞれに対応する
臓腑 (内臓) と経絡があり、その時間帯にその臓腑の気の巡りが最も盛んになる**
とする中医学の古典的な考え方です。十二支 (子・丑・寅…) で各刻を呼びます。

| 刻 | 時間 | 臓腑 | 経絡 |
|---|---|---|---|
| 子 | 23:00–01:00 | 胆 | 胆経 |
| 丑 | 01:00–03:00 | 肝 | 肝経 |
| 寅 | 03:00–05:00 | 肺 | 肺経 |
| 卯 | 05:00–07:00 | 大腸 | 大腸経 |
| 辰 | 07:00–09:00 | 胃 | 胃経 |
| 巳 | 09:00–11:00 | 脾 | 脾経 |
| 午 | 11:00–13:00 | 心 | 心経 |
| 未 | 13:00–15:00 | 小腸 | 小腸経 |
| 申 | 15:00–17:00 | 膀胱 | 膀胱経 |
| 酉 | 17:00–19:00 | 腎 | 腎経 |
| 戌 | 19:00–21:00 | 心包 | 心包経 |
| 亥 | 21:00–23:00 | 三焦 | 三焦経 |

このアプリの中核となるのが **「子丑の刻」(23:00–03:00)** です。
中医学では、この4時間に深く眠っていることが胆と肝の修復・解毒にとって
最も重要とされます。本アプリは記録ごとに **この時間帯を何%カバーできたか**
を算出し、日本語の助言とあわせて表示します
(例: 「子丑の刻を72%カバーしています。理想は23時までの就寝です。」)。
分析タブでは期間全体の平均カバー率も確認できます。

> 注記: 子午流注は伝統医学の理論であり、現代医学的に検証された指標ではありません。
> 本アプリは健康管理の参考情報を提供するものであり、医療目的の診断・治療には
> 使用できません。

### いびき検知について

記録タブのスイッチで有効にすると、睡眠計測中にマイクで音量を監視し、
一定の大きさの音が続いた場合に **約12秒の音声クリップを端末内に保存** します。
翌朝、記録を開いて「いびき ◯件を再生」から聞き返せます。

- 音声は **端末内のみ** に保存され、外部に送信されることは一切ありません。
- 記録を削除すると、紐づく音声ファイルも一緒に削除されます。
- 音量しきい値ベースの簡易的な検知です。機械学習によるいびき判別は行っていないため、
  寝言・物音・エアコンの音などを拾うことがあります。
- 一晩中マイクを使うため、**バッテリー消費が増えます**。充電しながらの使用を推奨します。

---

## 2. 前提条件 (Flutter SDK のインストール)

Flutter SDK 3.22 以降 / Dart 3.4 以降が必要です。

- 公式手順: <https://docs.flutter.dev/get-started/install>
- Windows の場合は winget でも導入できます:

```powershell
winget install --id=Google.Flutter -e
```

インストール後、環境が整っているか確認してください:

```bash
flutter --version
flutter doctor
```

Android ビルドには Android Studio + Android SDK、
iOS ビルドには macOS + Xcode が別途必要です。`flutter doctor` の指示に従って
不足分を解決してください。

---

## 3. セットアップ手順

### ⚠️ 最初に `flutter create .` を実行してください

このリポジトリは **`flutter create` を使わずに手で書かれたソースツリー** です。
そのため `android/`、`ios/`、`.metadata` などの**プラットフォーム用フォルダが
存在しません**。このままでは `flutter run` できません。

`pubspec.yaml` と `lib/main.dart` が既に存在するディレクトリで `flutter create .`
を実行すると、Flutter は **不足しているプラットフォーム側の足場だけを生成し、
既存の `lib/` や `pubspec.yaml` の内容は上書きしません**。

とはいえ、念のため **実行前にバックアップを取ることを強く推奨します**:

```bash
cd sleep-app

# 安全網: 先に git でスナップショットを取っておく
git init
git add -A
git commit -m "chore: 手書きソースツリーの初期状態"

# プラットフォームフォルダ (android/, ios/) を生成
flutter create .
```

`flutter create .` の後に `git status` を確認すれば、
既存ファイルが変更されていないことを検証できます。
万一 `pubspec.yaml` などが書き換わっていた場合は
`git checkout -- pubspec.yaml` で元に戻せます。

プラットフォームを絞りたい場合:

```bash
flutter create --platforms=android,ios .
```

### 依存パッケージの取得

```bash
flutter pub get
```

### 音源ファイルの配置

`assets/sounds/` には音源が同梱されていません。
ロイヤリティフリーの mp3 をご自身で用意し、以下の名前で配置してください:

- `assets/sounds/rain.mp3` — 雨音
- `assets/sounds/cat_purr.mp3` — 猫のゴロゴロ
- `assets/sounds/campfire.mp3` — 焚火の音
- `assets/sounds/singing_bowl.mp3` — シンギングボウル

詳細は [`assets/sounds/README.md`](assets/sounds/README.md) を参照してください。
ファイルが無くてもアプリは起動しますが、該当サウンドの再生時にエラーが表示されます。

### 実行

```bash
flutter run
```

---

## 4. プラットフォーム別の追加設定

`flutter create .` で生成された設定に、以下を手動で追記してください。
**いびき検知とアラームを使うために必須です。**

### Android — `android/app/src/main/AndroidManifest.xml`

`<manifest>` 直下 (`<application>` の外側) に追記:

```xml
<!-- いびき検知 (マイク録音) -->
<uses-permission android:name="android.permission.RECORD_AUDIO" />

<!-- アラーム通知 -->
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
<uses-permission android:name="android.permission.USE_EXACT_ALARM" />
<uses-permission android:name="android.permission.VIBRATE" />
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
```

また `android/app/build.gradle` で `minSdkVersion` を **23 以上** に設定してください
(`record` パッケージの要件)。

### iOS — `ios/Runner/Info.plist`

`<dict>` 内に追記:

```xml
<!-- いびき検知 (マイク録音) — 未設定だと起動時にクラッシュします -->
<key>NSMicrophoneUsageDescription</key>
<string>睡眠中のいびきを検知して記録するためにマイクを使用します。音声は端末内にのみ保存され、外部に送信されることはありません。</string>

<!-- 環境音・いびき録音をバックグラウンドで継続するため -->
<key>UIBackgroundModes</key>
<array>
  <string>audio</string>
</array>
```

`ios/Podfile` の platform 指定を `platform :ios, '12.0'` 以上にしてください。

---

## 5. 既知の制限

正直にお伝えしておきたい制約です。

### アラームは「通知」であり、本物の目覚まし時計ではありません

本アプリのアラームは `flutter_local_notifications` による
**スケジュール済みローカル通知**です。ネイティブの `AlarmManager` を使った、
画面を占有して鳴り続ける本格的なアラームではありません。したがって:

- 端末の**サイレント/集中モード**やおやすみモードで抑制されることがあります。
- Android のメーカー独自の**バッテリー最適化** (Xiaomi、OPPO、Huawei など) により、
  通知が遅延・欠落する場合があります。手動で「自動起動を許可」「バッテリー最適化から除外」
  の設定が必要なことがあります。
- Android 12+ では正確なアラームに `SCHEDULE_EXACT_ALARM` 権限が必要で、
  ユーザーが設定画面で許可する必要がある場合があります。
- iOS では通知音の長さに制限があり、鳴り続けることはありません。
- 端末の再起動後に通知が再登録されるのは、アプリを一度起動した後です。

**production 品質の目覚まし機能**を実現するには、Android の `AlarmManager` +
フルスクリーン Intent + フォアグラウンドサービス、iOS の Critical Alerts
(Apple の個別承認が必要) といった、追加のプラットフォーム固有実装が必要です。
現状の実装はそこまでは踏み込んでいません。

### いびき検知の制限

- **音量しきい値による簡易判定**です。いびき特有の周波数パターンを解析している
  わけではないため、誤検知・検知漏れがあります。
- iOS/Android ともに、OS がバックグラウンドの録音を停止することがあります。
  確実に記録したい場合は、画面を点けたまま充電して使用してください。
- クリップ録音中 (約12秒) は音量監視が一時停止します。
- バッテリー消費と端末内ストレージを消費します。不要な記録はこまめに削除してください。

### その他

- クラウド同期・バックアップ機能はありません。端末を初期化するとデータは失われます。
- ヘルスケア連携 (HealthKit / Google Fit) には対応していません。
- 睡眠段階 (レム/ノンレム) の推定は行いません。記録されるのは就寝〜起床の総時間です。
- 日本語 (ja) のみに対応しています。

---

## 6. プロジェクト構成

```
lib/
  main.dart                       アプリのエントリポイント
  core/
    theme/app_theme.dart          深い藍・紫を基調としたテーマ
    constants/app_constants.dart  定数
  data/
    db/database_helper.dart       sqflite シングルトン・スキーマ・マイグレーション
    models/                       SleepRecord / AlarmSetting / MeridianPeriod / SnoreEvent
    repositories/                 各モデルの CRUD
  features/
    home/                         ボトムナビの外枠
    sleep_tracking/               計測・手入力・記録一覧・いびき検知
    alarm/                        アラーム一覧と通知スケジューリング
    sounds/                       環境音の再生とスリープタイマー
    analysis/                     fl_chart によるグラフと統計
    meridian/                     子午流注データ・経絡時計・カバー率分析
```

## 7. 使用パッケージ

`flutter_riverpod` (状態管理) / `sqflite` + `path` + `path_provider` (永続化) /
`fl_chart` (グラフ) / `audioplayers` (音声再生) /
`flutter_local_notifications` + `timezone` (通知) / `intl` (日時整形) /
`shared_preferences` (設定) / `record` + `permission_handler` (いびき検知)

## 8. テスト

```bash
flutter test
```

`test/widget_test.dart` はホーム画面が描画されることを確認するスモークテストです。
素の `flutter test` では sqflite が動かないため、`sqflite_common_ffi` に
差し替えています (dev_dependencies に追加済み)。詳細はテストファイル冒頭の
コメントを参照してください。
