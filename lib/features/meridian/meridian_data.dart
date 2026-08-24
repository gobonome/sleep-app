import '../../data/models/meridian_period.dart';

/// 子午流注 — 十二支の刻と臓腑・経絡の対応表。
const List<MeridianPeriod> kMeridianPeriods = <MeridianPeriod>[
  MeridianPeriod(
    branch: '子',
    startHour: 23,
    endHour: 1,
    organ: '胆',
    meridian: '胆経',
    description:
        '一日の気が新たに巡り始める刻で、この時間に眠っていることが胆の働きと翌日の決断力を支えるとされ、'
        '子午流注では最も重要な入眠の時間帯です。',
    isIdealSleepWindow: true,
  ),
  MeridianPeriod(
    branch: '丑',
    startHour: 1,
    endHour: 3,
    organ: '肝',
    meridian: '肝経',
    description:
        '肝が血を蔵し体を修復する刻で、深く眠っていることが解毒と血の再生に不可欠とされ、'
        '起きて過ごすと肝を消耗すると考えられています。',
    isIdealSleepWindow: true,
  ),
  MeridianPeriod(
    branch: '寅',
    startHour: 3,
    endHour: 5,
    organ: '肺',
    meridian: '肺経',
    description: '肺が全身に気を配る刻で、静かな熟睡を保つことで呼吸が整い、目覚めの活力が養われるとされます。',
  ),
  MeridianPeriod(
    branch: '卯',
    startHour: 5,
    endHour: 7,
    organ: '大腸',
    meridian: '大腸経',
    description: '大腸が働く刻で、起床して白湯を飲み排便を済ませると老廃物の排出が促されるとされます。',
  ),
  MeridianPeriod(
    branch: '辰',
    startHour: 7,
    endHour: 9,
    organ: '胃',
    meridian: '胃経',
    description: '胃の働きが最も高まる刻で、温かい朝食をしっかり摂ることが一日の気血の源になるとされます。',
  ),
  MeridianPeriod(
    branch: '巳',
    startHour: 9,
    endHour: 11,
    organ: '脾',
    meridian: '脾経',
    description: '脾が食物から栄養を運ぶ刻で、集中力が高まるため頭を使う仕事に適しているとされます。',
  ),
  MeridianPeriod(
    branch: '午',
    startHour: 11,
    endHour: 13,
    organ: '心',
    meridian: '心経',
    description: '心の気が最も盛んな刻で、昼食後に20〜30分の短い昼寝をとると心を養い午後の活力が戻るとされます。',
  ),
  MeridianPeriod(
    branch: '未',
    startHour: 13,
    endHour: 15,
    organ: '小腸',
    meridian: '小腸経',
    description: '小腸が栄養を分別吸収する刻で、水分を十分に摂ると消化吸収が助けられるとされます。',
  ),
  MeridianPeriod(
    branch: '申',
    startHour: 15,
    endHour: 17,
    organ: '膀胱',
    meridian: '膀胱経',
    description: '膀胱経が巡る刻で、体を動かし水分を摂ることで代謝と排泄が促され、記憶力も高まるとされます。',
  ),
  MeridianPeriod(
    branch: '酉',
    startHour: 17,
    endHour: 19,
    organ: '腎',
    meridian: '腎経',
    description: '腎が精を蓄える刻で、夕食は軽めにし心身を休めることが生命力の貯蓄につながるとされます。',
  ),
  MeridianPeriod(
    branch: '戌',
    startHour: 19,
    endHour: 21,
    organ: '心包',
    meridian: '心包経',
    description: '心包が心を守る刻で、談笑や軽い散歩などで心をくつろがせると入眠の準備が整うとされます。',
  ),
  MeridianPeriod(
    branch: '亥',
    startHour: 21,
    endHour: 23,
    organ: '三焦',
    meridian: '三焦経',
    description: '三焦が全身の水路を通す刻で、照明を落とし静かに過ごして23時までに就寝する準備をするのが理想とされます。',
  ),
];

/// 指定時刻に対応する刻を返す。
MeridianPeriod meridianPeriodAt(DateTime time) {
  return kMeridianPeriods.firstWhere(
    (MeridianPeriod period) => period.containsDateTime(time),
    orElse: () => kMeridianPeriods.first,
  );
}

/// 現在時刻に対応する刻を返す。
MeridianPeriod currentMeridianPeriod() => meridianPeriodAt(DateTime.now());

/// 深睡眠の理想帯 (子・丑の刻) のみを返す。
List<MeridianPeriod> get idealSleepPeriods => kMeridianPeriods
    .where((MeridianPeriod period) => period.isIdealSleepWindow)
    .toList();

/// 就寝〜起床の区間と、日ごとに繰り返す時間帯の窓 (例: 23:00〜開始の240分間) との
/// 重なりを分単位で求める。子丑カバー率・十二支それぞれのカバー率の両方から使う
/// 共通ロジック。
int overlapMinutesWithDailyWindow(
  DateTime bedTime,
  DateTime wakeTime, {
  required int windowStartHour,
  required int windowMinutes,
}) {
  if (!wakeTime.isAfter(bedTime)) {
    return 0;
  }

  int total = 0;
  // 就寝日の前日から起床日まで、各日の windowStartHour 起点の窓を順に検査する。
  DateTime cursor = DateTime(bedTime.year, bedTime.month, bedTime.day)
      .subtract(const Duration(days: 1));
  final DateTime last = DateTime(wakeTime.year, wakeTime.month, wakeTime.day);

  while (!cursor.isAfter(last)) {
    final DateTime windowStart =
        DateTime(cursor.year, cursor.month, cursor.day, windowStartHour);
    final DateTime windowEnd =
        windowStart.add(Duration(minutes: windowMinutes));

    final DateTime start = bedTime.isAfter(windowStart) ? bedTime : windowStart;
    final DateTime end = wakeTime.isBefore(windowEnd) ? wakeTime : windowEnd;

    if (end.isAfter(start)) {
      total += end.difference(start).inMinutes;
    }
    cursor = cursor.add(const Duration(days: 1));
  }
  return total;
}
