import 'package:flutter_test/flutter_test.dart';
import 'package:night_sleep/features/home/domain/home_insight.dart';

/// 首页眉题问候与 hero 卡里那条结论的单元测试。
///
/// 两条都是纯函数：没有时钟、没有数据库。结论条只说**时长**这一件真的测过的事
/// ——它不该、也不会提到阶段或声音。
void main() {
  group('问候', () {
    // 四个时段的分界逐个钉住。分界本身是产品裁定（规格 §3.1），
    // 23:00–04:59 说「夜深了」而不是「晚安」——那一档覆盖的是还没睡的人。
    const cases = <(int, int, String)>[
      (4, 59, '夜深了'),
      (5, 0, '早安'),
      (11, 59, '早安'),
      (12, 0, '午安'),
      (17, 59, '午安'),
      (18, 0, '晚上好'),
      (22, 59, '晚上好'),
      (23, 0, '夜深了'),
      (0, 0, '夜深了'),
    ];

    for (final (hour, minute, expected) in cases) {
      test(
          '${hour.toString().padLeft(2, '0')}:'
          '${minute.toString().padLeft(2, '0')} → $expected', () {
        expect(greetingFor(DateTime(2026, 10, 16, hour, minute)), expected);
      });
    }
  });

  group('与历史记录的平均时长比较', () {
    test('没有可比较的记录时提示再记录一条', () {
      expect(durationInsightSentence([]), '再记一条，就能比较睡眠时长');
      expect(durationInsightSentence([480]), '再记一条，就能比较睡眠时长');
    });

    test('按实际条数计算平均值和比较文案', () {
      expect(
        durationInsightSentence([480, 360, 420]),
        '比前 2 条记录的平均时长多 90 分钟',
      );
    });

    test('之前超过七条时只取最近七条', () {
      expect(
        durationInsightSentence([600, ...List.filled(7, 480), 300, 300]),
        '比前 7 条记录的平均时长多 120 分钟',
      );
    });

    test('差值不足十分钟显示基本持平', () {
      for (final minutes in [471, 480, 489]) {
        expect(
          durationInsightSentence([minutes, 480]),
          '与前 1 条记录的平均时长基本持平',
        );
      }
    });

    test('差十分钟开始显示差值，少睡时显示绝对值', () {
      expect(
        durationInsightSentence([490, 480]),
        '比前 1 条记录的平均时长多 10 分钟',
      );
      expect(
        durationInsightSentence([470, 480]),
        '比前 1 条记录的平均时长少 10 分钟',
      );
    });
  });
}
