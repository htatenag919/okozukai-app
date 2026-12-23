import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/app.dart';
import 'package:okozukai_app/data/fake/fake_auth_repository.dart';
import 'package:okozukai_app/data/fake/fake_expense_repository.dart';
import 'package:okozukai_app/data/fake/fake_summary_api_client.dart';
import 'package:okozukai_app/logging/provider_logger.dart';
import 'package:okozukai_app/models/year_month.dart';
import 'package:okozukai_app/state/repository_providers.dart';

void main() {
  testWidgets('起動 → ログイン → ログアウトの操作で、ログが、決まった順番で出る', (tester) async {
    // 画面のテストでは、flutter_test が「テストの終わりに、debugPrint が元のままか」を
    // 検査する。後片付け（addTearDown）では間に合わないので、finally で自分で戻す。
    final logs = <String>[];
    final original = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) {
        logs.add(message);
      }
    };
    try {
      await runFlow(tester, logs);
    } finally {
      debugPrint = original;
    }
  });
}

/// 起動 → ログイン → ログアウトを操作して、そのたびに出たログを確かめる。
Future<void> runFlow(WidgetTester tester, List<String> logs) async {
  final thisMonth = YearMonth.now(); // 「選んだ月」の最初の値（今月）
  final auth = FakeAuthRepository(
    startupDelay: const Duration(milliseconds: 800),
    delay: const Duration(milliseconds: 500),
  );
  final expenses = FakeExpenseRepository();
  await tester.pumpWidget(
    ProviderScope(
      observers: const [LogProviderObserver()],
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        expenseRepositoryProvider.overrideWithValue(expenses),
        summaryApiClientProvider.overrideWithValue(
          FakeSummaryApiClient(auth: auth, expenses: expenses),
        ),
      ],
      child: const OkozukaiApp(),
    ),
  );

  // ① 起動: 起動画面が出る（まだ、ログイン状態が分からない）
  expect(logs, [
    '[Riverpod] 作られた: authRepositoryProvider = Instance of \'FakeAuthRepository\'',
    '[認証] ログイン状態の受け取りが始まった（最初の状態は 800ms 後に流す）',
    '[Riverpod] 作られた: authStateProvider = AsyncLoading<AppUser?>()',
    '[画面] OkozukaiApp の build: authState = AsyncLoading<AppUser?>()',
    '[画面] SplashPage の build（起動画面）',
  ]);

  // ② 0.8 秒後: 最初のログイン状態（null）が流れて、ログイン画面になる
  logs.clear();
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pump();
  expect(logs, [
    '[認証] 最初のログイン状態を流す: null',
    '[Riverpod] 変わった: authStateProvider: AsyncLoading<AppUser?>() → AsyncData<AppUser?>(value: null)',
    '[画面] OkozukaiApp の build: authState = AsyncData<AppUser?>(value: null)',
    '[Riverpod] 作られた: authControllerProvider = AsyncData<void>(value: null)',
    '[画面] LoginPage の build（ログイン実行中: false）',
  ]);

  // ③ ログインのボタンを押す
  logs.clear();
  await tester.enterText(
    find.byKey(const Key('emailField')),
    FakeAuthRepository.sampleEmail,
  );
  await tester.enterText(
    find.byKey(const Key('passwordField')),
    FakeAuthRepository.samplePassword,
  );
  await tester.tap(find.byKey(const Key('loginButton')));
  await tester.pump();
  expect(logs, [
    '[画面] 「ログイン」ボタンが押された',
    '[AuthController] signIn を頼まれた',
    '[Riverpod] 変わった: authControllerProvider: AsyncData<void>(value: null) → AsyncLoading<void>(value: null)',
    '[認証] signIn を頼まれた: test@example.com',
    '[画面] LoginPage の build（ログイン実行中: true）',
  ]);

  // ④ 0.5 秒後: ログイン状態が流れて、ログイン後の画面になる
  logs.clear();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump();
  expect(logs, [
    '[認証] ログイン状態を流す: AppUser(sample-user, test@example.com)',
    '[Riverpod] 変わった: authControllerProvider: AsyncLoading<void>(value: null) → AsyncData<void>(value: null)',
    '[Riverpod] 変わった: authStateProvider: AsyncData<AppUser?>(value: null) → AsyncData<AppUser?>(value: AppUser(sample-user, test@example.com))',
    '[画面] OkozukaiApp の build: authState = AsyncData<AppUser?>(value: AppUser(sample-user, test@example.com))',
    '[画面] HomeShell の build（選んでいるタブ: 一覧）',
    // 一覧の画面が、「選んだ月」の棚を、初めて読む（今月で作られる）
    '[Riverpod] 作られた: selectedMonthProvider = $thisMonth',
    // 続けて、支出の一覧の棚（expenseListProvider）を読む。まず「読み込み中」で作られ、
    // 偽物の支出の置き場所（expenseRepositoryProvider）から、その月の一覧を聞き始める。
    // 合計の棚（monthTotalProvider）は、読み込み中の間は 0 円
    '[Riverpod] 作られた: expenseRepositoryProvider = Instance of \'FakeExpenseRepository\'',
    '[支出] 一覧の受け取りが始まった: uid=sample-user $thisMonth',
    '[支出] 一覧を流す（最初）: $thisMonth 0件',
    '[Riverpod] 作られた: expenseListProvider = AsyncLoading<List<Expense>>()',
    '[Riverpod] 作られた: monthTotalProvider = 0',
    '[画面] ExpenseListPage の build（選んだ月: $thisMonth、合計: 0円）',
    // 集計の画面も、IndexedStack で同時に作られる。集計の棚（summaryProvider）が作られ、
    // 偽物の集計 API に、その月の集計を頼む（届くのは、このあと）
    '[Riverpod] 作られた: summaryApiClientProvider = Instance of \'FakeSummaryApiClient\'',
    '[集計] fetchSummary を頼まれた: $thisMonth',
    '[Riverpod] 作られた: summaryProvider = AsyncLoading<Summary>()',
    '[画面] SummaryPage の build（選んだ月: $thisMonth、集計: 読み込み中）',
    // 一覧が届く（いまは空）。合計の棚は作り直しになり、一覧の画面の build がもう一度動く
    '[Riverpod] 捨てられた: monthTotalProvider',
    '[Riverpod] 変わった: expenseListProvider: AsyncLoading<List<Expense>>() → AsyncData<List<Expense>>(value: [])',
    '[Riverpod] 捨てられた: monthTotalProvider',
    '[画面] ExpenseListPage の build（選んだ月: $thisMonth、合計: 0円）',
  ]);

  // ⑤ 上のメニューから「ログアウト」を選ぶ: ログイン画面に戻る
  logs.clear();
  await tester.tap(find.byKey(const Key('menuButton')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('ログアウト'));
  await tester.pumpAndSettle();
  expect(
    logs,
    containsAllInOrder([
      '[画面] メニューの「ログアウト」が選ばれた',
      '[AuthController] signOut を頼まれた',
      '[認証] signOut を頼まれた',
      '[認証] ログイン状態を流す: null',
      '[画面] OkozukaiApp の build: authState = AsyncData<AppUser?>(value: null)',
      '[画面] LoginPage の build（ログイン実行中: false）',
    ]),
  );

  // 後片付け: 画面を外して、偽物の待ち時間を残さない
  await tester.pumpWidget(const SizedBox());
}
