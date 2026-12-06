import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/models/category.dart';
import 'package:okozukai_app/validation/expense_validator.dart';

void main() {
  const validator = ExpenseValidator();

  group('validateAmount（FR-EXP-02）', () {
    test('空のときは「金額を入力してください」', () {
      expect(validator.validateAmount(''), '金額を入力してください');
      expect(validator.validateAmount('   '), '金額を入力してください');
    });

    test('境界値: 1 と 999,999 は OK', () {
      expect(validator.validateAmount('1'), isNull);
      expect(validator.validateAmount('999999'), isNull);
    });

    test('境界値: 0 と 1,000,000 は範囲外', () {
      expect(validator.validateAmount('0'), '金額は1〜999,999円で入力してください');
      expect(validator.validateAmount('1000000'), '金額は1〜999,999円で入力してください');
    });

    test('途中の値は OK', () {
      expect(validator.validateAmount('850'), isNull);
      expect(validator.validateAmount('12800'), isNull);
    });

    test('前後の空白は無視する', () {
      expect(validator.validateAmount(' 500 '), isNull);
    });

    test('先頭の 0 があっても、数字として読む', () {
      expect(validator.validateAmount('007'), isNull);
    });

    test('マイナスは、範囲外', () {
      expect(validator.validateAmount('-5'), '金額は1〜999,999円で入力してください');
    });

    test('大きすぎて整数に入らない数字も、範囲外', () {
      expect(
        validator.validateAmount('99999999999999999999'),
        '金額は1〜999,999円で入力してください',
      );
    });

    test('整数でないものは「金額は整数で入力してください」', () {
      const notIntegers = [
        '12.5', // 小数
        'abc', // 文字
        '１２３', // 全角の数字
        '1,000', // カンマ
        '+5', // プラス
        '0x10', // 16進数
        '1 000', // 途中の空白
        '5円', // 単位つき
      ];
      for (final text in notIntegers) {
        expect(
          validator.validateAmount(text),
          '金額は整数で入力してください',
          reason: '"$text"',
        );
      }
    });
  });

  group('validateCategory（FR-EXP-02）', () {
    test('未選択（null）のときは「カテゴリを選んでください」', () {
      expect(validator.validateCategory(null), 'カテゴリを選んでください');
    });

    test('5種類のどれを選んでも OK', () {
      for (final category in Category.values) {
        expect(validator.validateCategory(category), isNull);
      }
    });
  });

  group('validateDate（FR-EXP-02）', () {
    final today = DateTime(2026, 12, 6);

    test('今日と過去は OK', () {
      expect(validator.validateDate(DateTime(2026, 12, 6), today), isNull);
      expect(validator.validateDate(DateTime(2026, 12, 5), today), isNull);
      expect(validator.validateDate(DateTime(2020, 1, 1), today), isNull);
    });

    test('明日以降は「未来の日付は選べません」', () {
      expect(
        validator.validateDate(DateTime(2026, 12, 7), today),
        '未来の日付は選べません',
      );
      expect(
        validator.validateDate(DateTime(2027, 1, 1), today),
        '未来の日付は選べません',
      );
    });

    test('時刻は見ない（今日の夜でも、今日として OK）', () {
      final morning = DateTime(2026, 12, 6, 0, 0);
      expect(
        validator.validateDate(DateTime(2026, 12, 6, 23, 59), morning),
        isNull,
      );
    });

    test('月や年をまたぐ境界: 12/31 の翌日（1/1）は未来', () {
      final newYearsEve = DateTime(2026, 12, 31);
      expect(
        validator.validateDate(DateTime(2026, 12, 31), newYearsEve),
        isNull,
      );
      expect(
        validator.validateDate(DateTime(2027, 1, 1), newYearsEve),
        '未来の日付は選べません',
      );
    });
  });

  group('validateMemo（FR-EXP-02）', () {
    test('空でも OK（メモは任意）', () {
      expect(validator.validateMemo(''), isNull);
    });

    test('境界値: 50 文字は OK、51 文字は NG', () {
      expect(validator.validateMemo('あ' * 50), isNull);
      expect(validator.validateMemo('あ' * 51), 'メモは50文字以内で入力してください');
    });

    test('絵文字は1文字として数える（コードポイントで数える）', () {
      // 「😀」は、text.length では 2 と数えられるが、1文字として数える。
      expect('😀'.length, 2);
      expect(validator.validateMemo('😀' * 50), isNull);
      expect(validator.validateMemo('😀' * 51), 'メモは50文字以内で入力してください');
    });
  });
}
