import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/data/fake/sample_data.dart';
import 'package:okozukai_app/models/category.dart';
import 'package:okozukai_app/models/year_month.dart';

void main() {
  group('buildSampleExpenses', () {
    final today = DateTime(2026, 12, 20);

    test('今月に8件、前の月に3件ある', () {
      final samples = buildSampleExpenses(today);

      final thisMonth = samples.where(
        (e) => YearMonth.fromDate(e.date) == const YearMonth(2026, 12),
      );
      final lastMonth = samples.where(
        (e) => YearMonth.fromDate(e.date) == const YearMonth(2026, 11),
      );
      expect(thisMonth.length, 8);
      expect(lastMonth.length, 3);
      expect(samples.length, 11);
    });

    test('5つのカテゴリが、すべて入っている（円グラフで色が分かれる）', () {
      final categories = buildSampleExpenses(today).map((e) => e.category);

      expect(categories.toSet(), Category.values.toSet());
    });

    test('金額は 1〜999,999、メモは50文字以内（入力ルールの範囲）', () {
      for (final expense in buildSampleExpenses(today)) {
        expect(expense.amount, inInclusiveRange(1, 999999));
        expect(expense.memo.runes.length, lessThanOrEqualTo(50));
      }
    });

    test('今月の初めでも、日付が今日より後にならない', () {
      final firstDay = DateTime(2026, 12, 1);

      for (final expense in buildSampleExpenses(firstDay)) {
        expect(
          expense.date.isAfter(firstDay),
          false,
          reason: '${expense.date}',
        );
      }
    });

    test('1月でも、前の月は前の年の12月になる', () {
      final january = DateTime(2027, 1, 15);

      final lastMonth = buildSampleExpenses(
        january,
      ).where((e) => YearMonth.fromDate(e.date) == const YearMonth(2026, 12));

      expect(lastMonth.length, 3);
    });

    test('id と isPending は、まだ決まっていない（seed が決める）', () {
      for (final expense in buildSampleExpenses(today)) {
        expect(expense.id, isNull);
        expect(expense.isPending, false);
      }
    });
  });
}
