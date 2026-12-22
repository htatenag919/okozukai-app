import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/models/year_month.dart';
import 'package:okozukai_app/ui/widgets/month_selector.dart';

Future<void> pumpSelector(
  WidgetTester tester, {
  required YearMonth month,
  VoidCallback? onPrevious,
  VoidCallback? onNext,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MonthSelector(
          month: month,
          onPrevious: onPrevious ?? () {},
          onNext: onNext ?? () {},
        ),
      ),
    ),
  );
}

String labelText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('monthLabel'))).data!;

void main() {
  group('表示', () {
    testWidgets('「2026年12月」の形で出る', (tester) async {
      await pumpSelector(tester, month: const YearMonth(2026, 12));

      expect(labelText(tester), '2026年12月');
    });

    testWidgets('1桁の月は、0 を付けない（2026年1月）', (tester) async {
      await pumpSelector(tester, month: const YearMonth(2026, 1));

      expect(labelText(tester), '2026年1月');
    });

    testWidgets('渡す月が変わると、表示も変わる', (tester) async {
      await pumpSelector(tester, month: const YearMonth(2026, 12));
      await pumpSelector(tester, month: const YearMonth(2027, 1));

      expect(labelText(tester), '2027年1月');
    });
  });

  group('ボタン', () {
    testWidgets('「前の月」を押すと、onPrevious だけが呼ばれる', (tester) async {
      var previous = 0;
      var next = 0;
      await pumpSelector(
        tester,
        month: const YearMonth(2026, 12),
        onPrevious: () => previous++,
        onNext: () => next++,
      );

      await tester.tap(find.byKey(const Key('previousMonthButton')));

      expect(previous, 1);
      expect(next, 0);
    });

    testWidgets('「次の月」を押すと、onNext だけが呼ばれる', (tester) async {
      var previous = 0;
      var next = 0;
      await pumpSelector(
        tester,
        month: const YearMonth(2026, 12),
        onPrevious: () => previous++,
        onNext: () => next++,
      );

      await tester.tap(find.byKey(const Key('nextMonthButton')));

      expect(previous, 0);
      expect(next, 1);
    });

    testWidgets('この部品は、月を自分では変えない（呼ぶ側が、渡す月を変える）', (tester) async {
      await pumpSelector(tester, month: const YearMonth(2026, 12));

      await tester.tap(find.byKey(const Key('nextMonthButton')));
      await tester.pump();

      expect(labelText(tester), '2026年12月');
    });
  });
}
