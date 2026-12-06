import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/models/year_month.dart';

void main() {
  group('YearMonth.previous / next', () {
    test('前の月・次の月', () {
      expect(const YearMonth(2026, 6).previous(), const YearMonth(2026, 5));
      expect(const YearMonth(2026, 6).next(), const YearMonth(2026, 7));
    });

    test('1月の前は、前の年の12月', () {
      expect(const YearMonth(2026, 1).previous(), const YearMonth(2025, 12));
    });

    test('12月の次は、次の年の1月', () {
      expect(const YearMonth(2026, 12).next(), const YearMonth(2027, 1));
    });
  });

  group('YearMonth.startDate / endDateExclusive', () {
    test('月初と翌月初', () {
      const month = YearMonth(2026, 5);

      expect(month.startDate(), '2026-05-01');
      expect(month.endDateExclusive(), '2026-06-01');
    });

    test('12月の翌月初は、次の年の1月1日', () {
      const month = YearMonth(2026, 12);

      expect(month.startDate(), '2026-12-01');
      expect(month.endDateExclusive(), '2027-01-01');
    });
  });

  group('YearMonth.parse', () {
    test('"2026-12" から作れる', () {
      expect(YearMonth.parse('2026-12'), const YearMonth(2026, 12));
      expect(YearMonth.parse('2026-01'), const YearMonth(2026, 1));
    });

    test('形式が違うときは FormatException', () {
      for (final text in [
        '2026-1',
        '202612',
        'abc',
        '',
        '2026-1-1',
        ' 2026-12',
      ]) {
        expect(
          () => YearMonth.parse(text),
          throwsFormatException,
          reason: '"$text"',
        );
      }
    });

    test('月が 1〜12 でないときは FormatException', () {
      expect(() => YearMonth.parse('2026-13'), throwsFormatException);
      expect(() => YearMonth.parse('2026-00'), throwsFormatException);
    });
  });

  group('YearMonth の文字と比較', () {
    test('toString は、月を2桁にそろえる', () {
      expect(const YearMonth(2026, 1).toString(), '2026-01');
      expect(const YearMonth(2026, 12).toString(), '2026-12');
    });

    test('toString から parse で戻せる', () {
      const month = YearMonth(2026, 3);

      expect(YearMonth.parse(month.toString()), month);
    });

    test('同じ年月なら、同じとみなす', () {
      expect(const YearMonth(2026, 12), const YearMonth(2026, 12));
      expect(
        const YearMonth(2026, 12).hashCode,
        const YearMonth(2026, 12).hashCode,
      );
      expect(const YearMonth(2026, 12) == const YearMonth(2026, 11), false);
    });

    test('fromDate: 日付から、その日が含まれる年月を作る', () {
      expect(
        YearMonth.fromDate(DateTime(2026, 12, 31)),
        const YearMonth(2026, 12),
      );
    });

    test('範囲外の月は、開発中のエラーで気づける', () {
      expect(() => YearMonth(2026, 0), throwsA(isA<AssertionError>()));
      expect(() => YearMonth(2026, 13), throwsA(isA<AssertionError>()));
    });
  });
}
