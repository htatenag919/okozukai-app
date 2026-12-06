import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/models/category.dart';
import 'package:okozukai_app/models/expense.dart';

void main() {
  group('Expense.toFirestore', () {
    test('保存する形（amount, category, date, memo）になる', () {
      final expense = Expense(
        amount: 850,
        category: Category.food,
        date: DateTime(2026, 1, 5),
        memo: 'ランチ',
      );

      expect(expense.toFirestore(), {
        'amount': 850,
        'category': 'food',
        'date': '2026-01-05',
        'memo': 'ランチ',
      });
    });

    test('日付は、月と日が1桁でも2桁にそろう', () {
      final expense = Expense(
        amount: 1,
        category: Category.other,
        date: DateTime(2026, 3, 9),
      );

      expect(expense.toFirestore()['date'], '2026-03-09');
    });

    test('メモを省くと、空文字で保存される', () {
      final expense = Expense(
        amount: 100,
        category: Category.daily,
        date: DateTime(2026, 12, 1),
      );

      expect(expense.toFirestore()['memo'], '');
    });

    test('id と isPending は保存しない', () {
      final expense = Expense(
        id: 'abc',
        amount: 100,
        category: Category.daily,
        date: DateTime(2026, 12, 1),
        isPending: true,
      );

      expect(
        expense.toFirestore().keys,
        unorderedEquals(['amount', 'category', 'date', 'memo']),
      );
    });
  });

  group('Expense.fromFirestore', () {
    test('保存された形から作れる', () {
      final expense = Expense.fromFirestore('abc', {
        'amount': 3500,
        'category': 'transport',
        'date': '2026-12-03',
        'memo': '電車',
      });

      expect(expense.id, 'abc');
      expect(expense.amount, 3500);
      expect(expense.category, Category.transport);
      expect(expense.date, DateTime(2026, 12, 3));
      expect(expense.memo, '電車');
      expect(expense.isPending, false);
    });

    test('isPending を指定できる（まだサーバーに届いていないとき）', () {
      final expense = Expense.fromFirestore('abc', {
        'amount': 100,
        'category': 'food',
        'date': '2026-12-01',
        'memo': '',
      }, isPending: true);

      expect(expense.isPending, true);
    });

    test('変換して戻しても、同じ値になる', () {
      final original = Expense(
        id: 'abc',
        amount: 999999,
        category: Category.hobby,
        date: DateTime(2026, 2, 28),
        memo: '最大の金額',
      );

      final restored = Expense.fromFirestore('abc', original.toFirestore());

      expect(restored, original);
    });

    test('知らないカテゴリのときは ArgumentError', () {
      expect(
        () => Expense.fromFirestore('abc', {
          'amount': 100,
          'category': 'game',
          'date': '2026-12-01',
          'memo': '',
        }),
        throwsArgumentError,
      );
    });

    test('日付の形式が違うときは FormatException', () {
      for (final badDate in ['2026/12/01', 'abc', '2026-13-45']) {
        expect(
          () => Expense.fromFirestore('abc', {
            'amount': 100,
            'category': 'food',
            'date': badDate,
            'memo': '',
          }),
          throwsFormatException,
          reason: badDate,
        );
      }
    });
  });

  group('Expense の比較', () {
    test('すべての値が同じなら、同じ支出とみなす', () {
      final a = Expense(
        id: 'abc',
        amount: 100,
        category: Category.food,
        date: DateTime(2026, 12, 1),
      );
      final b = Expense(
        id: 'abc',
        amount: 100,
        category: Category.food,
        date: DateTime(2026, 12, 1),
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('1つでも違えば、違う支出とみなす', () {
      final base = Expense(
        id: 'abc',
        amount: 100,
        category: Category.food,
        date: DateTime(2026, 12, 1),
      );
      final differentAmount = Expense(
        id: 'abc',
        amount: 101,
        category: Category.food,
        date: DateTime(2026, 12, 1),
      );

      expect(base == differentAmount, false);
    });
  });
}
