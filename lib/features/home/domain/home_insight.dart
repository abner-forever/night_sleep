/// 首页眉题那句问候与 hero 卡里那条结论。
///
/// **纯函数**：没有时钟、没有数据库。时间由调用方从 `homeNowProvider` 取
/// （测试靠它冻结「现在」），记录由调用方从 `sleepEntriesProvider` 取。
///
/// 结论条这一条是超出原型的产品决定（原型末层有这个元素，但使用方第 3 条
/// 把它的地位提上来了），见总规格 §8 偏差 #70 与
/// [静谧夜色 + 柔和晨光](../../../../docs/superpowers/specs/2026-10-16-quiet-night-visual-language.md) §4.1.1。
library;

import '../../sleep/domain/sleep_math.dart';

/// 首页那行问候。时段分界见规格 §3.1。
///
/// 23:00–04:59 是「夜深了」而不是「晚安」：这一档覆盖的是**还没睡**的人，
/// 说「晚安」等于替用户宣布他要去睡了。
String greetingFor(DateTime now) {
  final hour = now.hour;
  if (hour >= 5 && hour < 12) return '早安';
  if (hour >= 12 && hour < 18) return '午安';
  if (hour >= 18 && hour < 23) return '晚上好';
  return '夜深了';
}

/// 将最新一条记录的时长与之前最多 7 条记录比较。
String durationInsightSentence(Iterable<int> minutesNewestFirst) {
  final recent = minutesNewestFirst.take(8).toList();
  if (recent.length < 2) return '再记一条，就能比较睡眠时长';

  final count = recent.length - 1;
  final average = recent.skip(1).reduce((a, b) => a + b) / count;
  final delta = (recent.first - average).round();
  final baseline = count == 1 ? '上一次' : '前 $count 条平均时长';
  if (delta.abs() < 10) return '与$baseline基本持平';
  final difference = formatDuration(Duration(minutes: delta.abs()));
  return '比$baseline${delta > 0 ? '多' : '少'} $difference';
}
