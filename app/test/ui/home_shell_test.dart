import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/data/fake/fake_auth_repository.dart';
import 'package:okozukai_app/data/fake/fake_expense_repository.dart';
import 'package:okozukai_app/data/fake/fake_summary_api_client.dart';
import 'package:okozukai_app/models/category.dart';
import 'package:okozukai_app/models/expense.dart';
import 'package:okozukai_app/models/year_month.dart';
import 'package:okozukai_app/state/repository_providers.dart';
import 'package:okozukai_app/ui/home_shell.dart';
import 'package:okozukai_app/ui/widgets/month_selector.dart';

const listPageKey = Key('monthTotal'); // 一覧画面にある「月の合計」
const summaryPageText = 'データがありません'; // 支出がないときの集計画面
const menuButtonKey = Key('menuButton');

/// ログイン済みの状態で、ログイン後の画面（HomeShell）だけを表示する。
/// 支出の置き場所（[expenses]）は、最初は空。
Future<FakeAuthRepository> pumpHomeShell(
  WidgetTester tester, {
  FakeExpenseRepository? expenses,
}) async {
  final auth = FakeAuthRepository();
  final expenseRepository = expenses ?? FakeExpenseRepository();
  await tester.runAsync(
    () => auth.signIn(
      FakeAuthRepository.sampleEmail,
      FakeAuthRepository.samplePassword,
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        expenseRepositoryProvider.overrideWithValue(expenseRepository),
        summaryApiClientProvider.overrideWithValue(
          FakeSummaryApiClient(auth: auth, expenses: expenseRepository),
        ),
      ],
      child: const MaterialApp(home: HomeShell()),
    ),
  );
  // 偽物の認証が、作った直後に動かしているタイマーを、終わらせておく。
  await tester.pump(const Duration(milliseconds: 1));
  return auth;
}

/// 画面に見えている「2026年12月」の文字（見えていない画面の分は、数えない）。
String shownMonth(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('monthLabel'))).data!;

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 500));
}

int selectedTabIndex(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

void main() {
  group('下のタブ', () {
    testWidgets('「一覧」「集計」の2つがあり、最初は「一覧」が選ばれている', (tester) async {
      await pumpHomeShell(tester);

      expect(find.text('一覧'), findsOneWidget);
      expect(find.text('集計'), findsOneWidget);
      expect(selectedTabIndex(tester), 0);
      expect(find.byKey(listPageKey), findsOneWidget);
      expect(find.text(summaryPageText), findsNothing);
    });

    testWidgets('「集計」を押すと集計の画面になり、「一覧」を押すと一覧に戻る', (tester) async {
      await pumpHomeShell(tester);

      await tester.tap(find.text('集計'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(selectedTabIndex(tester), 1);
      expect(find.text(summaryPageText), findsOneWidget);
      expect(find.byKey(listPageKey), findsNothing);

      await tester.tap(find.text('一覧'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(selectedTabIndex(tester), 0);
      expect(find.byKey(listPageKey), findsOneWidget);
      expect(find.text(summaryPageText), findsNothing);
    });
  });

  group('ログアウトのメニュー（FR-AUTH-04）', () {
    testWidgets('一覧の画面の上に、メニューがあり、集計の画面にはない', (tester) async {
      await pumpHomeShell(tester);
      expect(find.byKey(menuButtonKey), findsOneWidget);

      await tester.tap(find.text('集計'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(menuButtonKey), findsNothing);
    });

    testWidgets('メニューを開くと、「ログアウト」が出る。選ぶまでは、ログアウトしない', (tester) async {
      final auth = await pumpHomeShell(tester);

      expect(find.text('ログアウト'), findsNothing);
      await tester.tap(find.byKey(menuButtonKey));
      await tester.pumpAndSettle();

      expect(find.text('ログアウト'), findsOneWidget);
      expect(auth.currentUser, isNotNull);
    });

    testWidgets('「ログアウト」を選ぶと、ログアウトする', (tester) async {
      final auth = await pumpHomeShell(tester);

      await tester.tap(find.byKey(menuButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ログアウト'));
      await tester.pumpAndSettle();

      expect(auth.currentUser, isNull);
    });
  });
  group('月の切り替え（FR-LIST-04、FR-SUM-02）', () {
    final now = YearMonth.now();

    testWidgets('一覧の画面に、今月が出る。前の月・次の月で、表示が変わる', (tester) async {
      await pumpHomeShell(tester);
      expect(shownMonth(tester), MonthSelector.labelOf(now));

      await tapAndSettle(tester, find.byKey(const Key('previousMonthButton')));
      expect(shownMonth(tester), MonthSelector.labelOf(now.previous()));

      await tapAndSettle(tester, find.byKey(const Key('nextMonthButton')));
      await tapAndSettle(tester, find.byKey(const Key('nextMonthButton')));
      expect(shownMonth(tester), MonthSelector.labelOf(now.next()));
    });

    testWidgets('一覧で変えた月は、集計の画面でも、同じ月になる', (tester) async {
      await pumpHomeShell(tester);

      await tapAndSettle(tester, find.byKey(const Key('previousMonthButton')));
      await tapAndSettle(tester, find.text('集計'));

      expect(shownMonth(tester), MonthSelector.labelOf(now.previous()));
    });

    testWidgets('集計で変えた月は、一覧に戻っても、同じ月になる', (tester) async {
      await pumpHomeShell(tester);

      await tapAndSettle(tester, find.text('集計'));
      await tapAndSettle(tester, find.byKey(const Key('nextMonthButton')));
      await tapAndSettle(tester, find.text('一覧'));

      expect(shownMonth(tester), MonthSelector.labelOf(now.next()));
    });
  });

  group('集計タブを選ぶたびに、集計を取り直す（FR-SUM-04、詳細設計 5.6）', () {
    testWidgets('一覧にいる間にサーバーに届いた支出が、集計タブを選ぶと反映される', (tester) async {
      final expenses = FakeExpenseRepository();
      await pumpHomeShell(tester, expenses: expenses);
      // ログインしたとき、集計画面も作られて、集計を取っている（まだ 0 円）。
      await tester.tap(find.text('集計'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(summaryPageText), findsOneWidget);
      await tester.tap(find.text('一覧'));
      await tester.pump(const Duration(milliseconds: 500));

      // 一覧のタブにいる間に、支出がサーバーに届く。
      expenses.seed(FakeAuthRepository.sampleUid, [
        Expense(amount: 1500, category: Category.food, date: DateTime.now()),
      ]);
      await tester.tap(find.text('集計'));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text(summaryPageText), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const Key('summaryTotal'))).data,
        '合計 1,500円',
      );
    });
  });
}
