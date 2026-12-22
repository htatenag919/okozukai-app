import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/data/fake/fake_expense_repository.dart';
import 'package:okozukai_app/models/app_user.dart';
import 'package:okozukai_app/models/category.dart';
import 'package:okozukai_app/models/expense.dart';
import 'package:okozukai_app/models/year_month.dart';
import 'package:okozukai_app/state/auth_providers.dart';
import 'package:okozukai_app/state/repository_providers.dart';
import 'package:okozukai_app/state/selected_month_provider.dart';
import 'package:okozukai_app/ui/expense_list_page.dart';
import 'package:okozukai_app/ui/widgets/expense_tile.dart';

/// 選んだ月を、2026年12月に固定する（今月だと、テストの結果が日によって変わるため）。
class _December2026 extends SelectedMonthNotifier {
  @override
  YearMonth build() => const YearMonth(2026, 12);
}

const _user = AppUser(uid: 'u1', email: 'test@example.com');

Expense _expense(
  int month,
  int day,
  int amount, {
  Category category = Category.food,
  String memo = '',
}) => Expense(
  amount: amount,
  category: category,
  date: DateTime(2026, month, day),
  memo: memo,
);

/// 一覧画面だけを表示する。偽物の支出に、12月の3件と、11月の1件を入れておく。
Future<FakeExpenseRepository> pumpListPage(WidgetTester tester) async {
  final repository = FakeExpenseRepository();
  repository.seed('u1', [
    _expense(12, 1, 1000, category: Category.food, memo: 'ランチ'),
    _expense(12, 15, 12800, category: Category.hobby, memo: 'ゲーム'),
    _expense(12, 8, 300, category: Category.transport),
    _expense(11, 30, 450, category: Category.daily, memo: '先月の分'),
  ]);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(_user)),
        expenseRepositoryProvider.overrideWithValue(repository),
        selectedMonthProvider.overrideWith(_December2026.new),
      ],
      child: const MaterialApp(home: ExpenseListPage()),
    ),
  );
  await tester.pumpAndSettle(); // ログイン状態と一覧が届く
  return repository;
}

String totalText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('monthTotal'))).data!;

List<String> shownMemos(WidgetTester tester) => tester
    .widgetList<ExpenseTile>(find.byType(ExpenseTile))
    .map((tile) => tile.expense.memo)
    .toList();

Future<void> tapAndPump(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  group('formatYen（FR-LIST-01、FR-LIST-02）', () {
    test('3桁ごとにカンマを入れて、「円」を付ける', () {
      expect(formatYen(0), '0円');
      expect(formatYen(300), '300円');
      expect(formatYen(12800), '12,800円');
      expect(formatYen(999999), '999,999円');
    });
  });

  group('一覧（FR-LIST-01）', () {
    testWidgets('選んだ月の支出だけが、日付の新しい順に並ぶ', (tester) async {
      await pumpListPage(tester);

      // 12/15（ゲーム）、12/08（メモなし）、12/01（ランチ）。11月の分は出ない。
      expect(shownMemos(tester), ['ゲーム', '', 'ランチ']);
      expect(find.text('先月の分'), findsNothing);
    });

    testWidgets('1行に、日付・カテゴリ・メモ・金額が出る。メモがなければ出さない', (tester) async {
      await pumpListPage(tester);

      expect(find.text('12/15'), findsOneWidget);
      expect(find.text('趣味'), findsOneWidget);
      expect(find.text('ゲーム'), findsOneWidget);
      expect(find.text('12,800円'), findsOneWidget);
      // メモのない 12/08 の行には、メモの文字がない（カテゴリ名と金額だけ）。
      expect(find.text('交通'), findsOneWidget);
      expect(find.text('300円'), findsOneWidget);
    });

    testWidgets('届いている支出には、「未送信」の印を出さない', (tester) async {
      await pumpListPage(tester);

      expect(find.byKey(const Key('pendingMark')), findsNothing);
    });

    testWidgets('まだサーバーに届いていない支出には、「未送信」の印を出す（FR-EXP-05）', (tester) async {
      final repository = await pumpListPage(tester);

      repository.setOffline(true); // 通信なし。書き込みは、届かないまま
      unawaited(repository.add('u1', _expense(12, 20, 500, memo: '追加')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pendingMark')), findsOneWidget);
      expect(shownMemos(tester).first, '追加'); // 12/20 が、いちばん新しい
    });

    testWidgets('読み込み中は、インジケーターを出す', (tester) async {
      final repository = FakeExpenseRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => Stream.value(_user)),
            expenseRepositoryProvider.overrideWithValue(repository),
            selectedMonthProvider.overrideWith(_December2026.new),
          ],
          child: const MaterialApp(home: ExpenseListPage()),
        ),
      );

      // まだ、何も届いていない。
      expect(find.byKey(const Key('listLoading')), findsOneWidget);

      await tester.pumpAndSettle(); // 届く
      expect(find.byKey(const Key('listLoading')), findsNothing);
    });
  });

  group('月の合計（FR-LIST-02）', () {
    testWidgets('選んだ月の金額の合計が出る', (tester) async {
      await pumpListPage(tester);

      expect(totalText(tester), '合計 14,100円'); // 1000 + 12800 + 300
    });

    testWidgets('支出を足すと、合計が変わる', (tester) async {
      final repository = await pumpListPage(tester);

      repository.setOffline(true);
      unawaited(repository.add('u1', _expense(12, 20, 500)));
      await tester.pumpAndSettle();

      expect(totalText(tester), '合計 14,600円');
    });
  });

  group('月の切り替え（FR-LIST-04）', () {
    testWidgets('「前の月」を押すと、その月の一覧と合計に変わる', (tester) async {
      await pumpListPage(tester);

      await tapAndPump(tester, find.byKey(const Key('previousMonthButton')));

      expect(find.text('2026年11月'), findsOneWidget);
      expect(shownMemos(tester), ['先月の分']);
      expect(totalText(tester), '合計 450円');
    });

    testWidgets('「次の月」で戻すと、元の一覧と合計に戻る', (tester) async {
      await pumpListPage(tester);

      await tapAndPump(tester, find.byKey(const Key('previousMonthButton')));
      await tapAndPump(tester, find.byKey(const Key('nextMonthButton')));

      expect(shownMemos(tester), ['ゲーム', '', 'ランチ']);
      expect(totalText(tester), '合計 14,100円');
    });
  });

  group('0件のとき（FR-LIST-03）', () {
    testWidgets('「まだ記録がありません」と、合計 0円が出る', (tester) async {
      await pumpListPage(tester);

      // 支出のない 2027年1月まで進める。
      await tapAndPump(tester, find.byKey(const Key('nextMonthButton')));

      expect(find.text('2027年1月'), findsOneWidget);
      expect(find.text('まだ記録がありません'), findsOneWidget);
      expect(find.byType(ExpenseTile), findsNothing);
      expect(totalText(tester), '合計 0円');
    });

    testWidgets('支出がある月では、「まだ記録がありません」は出ない', (tester) async {
      await pumpListPage(tester);

      expect(find.text('まだ記録がありません'), findsNothing);
    });
  });
}
