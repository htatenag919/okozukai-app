import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/models/category.dart';
import 'package:okozukai_app/models/summary.dart';
import 'package:okozukai_app/ui/widgets/category_pie_chart.dart';

void main() {
  group('percentOf（FR-SUM-01）', () {
    test('金額 ÷ 総合計 を、整数%にする', () {
      expect(percentOf(250, 1000), 25);
      expect(percentOf(1000, 1000), 100);
      expect(percentOf(0, 1000), 0);
    });

    test('四捨五入する（0.5 は切り上げ）', () {
      expect(percentOf(1, 3), 33); // 33.33…
      expect(percentOf(2, 3), 67); // 66.66…
      expect(percentOf(1, 8), 13); // 12.5
      expect(percentOf(1, 200), 1); // 0.5
      expect(percentOf(1, 201), 0); // 0.49…
    });

    test('総合計が 0 のときは 0（0 で割らない）', () {
      expect(percentOf(0, 0), 0);
    });

    test('四捨五入のため、足して 100 にならないことがある（許容する）', () {
      final percents = [percentOf(1, 3), percentOf(1, 3), percentOf(1, 3)];
      expect(percents.reduce((a, b) => a + b), 99);
    });
  });

  group('CategoryPieChart（FR-SUM-01）', () {
    testWidgets('1円以上のカテゴリだけを、カテゴリの色で描く', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SizedBox(
            width: 300,
            height: 300,
            child: CategoryPieChart(
              byCategory: [
                CategoryTotal(category: Category.food, amount: 3000),
                CategoryTotal(category: Category.daily, amount: 0),
                CategoryTotal(category: Category.transport, amount: 1000),
                CategoryTotal(category: Category.hobby, amount: 0),
                CategoryTotal(category: Category.other, amount: 0),
              ],
            ),
          ),
        ),
      );

      final sections = tester
          .widget<PieChart>(find.byType(PieChart))
          .data
          .sections;
      expect(sections.map((s) => s.value), [3000, 1000]);
      expect(sections.map((s) => s.color), [
        categoryColors[Category.food],
        categoryColors[Category.transport],
      ]);
      expect(sections.every((s) => !s.showTitle), isTrue); // 扇形の中に文字を出さない
    });

    test('5つのカテゴリすべてに、色が決まっている', () {
      expect(categoryColors.keys.toSet(), Category.values.toSet());
    });
  });
}
