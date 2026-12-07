import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/data/fake/fake_auth_repository.dart';
import 'package:okozukai_app/data/fake/fake_expense_repository.dart';
import 'package:okozukai_app/data/fake/fake_summary_api_client.dart';
import 'package:okozukai_app/models/category.dart';
import 'package:okozukai_app/models/expense.dart';
import 'package:okozukai_app/models/year_month.dart';

import 'provider_logger_test.dart' show captureLogs;

void main() {
  group('偽物の認証のログ', () {
    test('ログインが成功すると、頼まれたログと、状態を流したログが、順に出る', () async {
      final logs = captureLogs();
      final auth = FakeAuthRepository();

      await auth.signIn(
        FakeAuthRepository.sampleEmail,
        FakeAuthRepository.samplePassword,
      );

      expect(logs, [
        '[認証] signIn を頼まれた: test@example.com',
        '[認証] ログイン状態を流す: AppUser(sample-user, test@example.com)',
      ]);
    });

    test('ログインが失敗すると、失敗のログが出る（状態は流さない）', () async {
      final logs = captureLogs();
      final auth = FakeAuthRepository();

      await expectLater(
        auth.signIn(FakeAuthRepository.sampleEmail, 'wrong'),
        throwsA(anything),
      );

      expect(logs, [
        '[認証] signIn を頼まれた: test@example.com',
        '[認証] 失敗: メールアドレスまたはパスワードが違います',
      ]);
    });

    test('ログイン状態の受け取りを始めると、最初の状態を流すログが出る', () async {
      final logs = captureLogs();
      final auth = FakeAuthRepository();
      final subscription = auth.authStateChanges().listen((_) {});
      await pumpEventQueue();

      expect(
        logs,
        containsAllInOrder([
          startsWith('[認証] ログイン状態の受け取りが始まった'),
          '[認証] 最初のログイン状態を流す: null',
        ]),
      );
      await subscription.cancel();
      expect(logs.last, '[認証] ログイン状態の受け取りが終わった');
    });
  });

  group('偽物の支出のログ', () {
    final december = const YearMonth(2026, 12);
    final expense = Expense(
      amount: 100,
      category: Category.food,
      date: DateTime(2026, 12, 5),
    );

    test('通信なしで追加すると、「待つ」ログが出て、通信が戻ると「反映された」ログが出る', () async {
      final logs = captureLogs();
      final repo = FakeExpenseRepository();

      repo.setOffline(true);
      final future = repo.add('u1', expense);
      repo.setOffline(false);
      await future;

      expect(logs, [
        '[支出] 通信を切り替えた: 通信なし',
        '[支出] add を頼まれた: id=fake-0001 金額=100',
        '[支出] 通信なしのため、送信を待つ: id=fake-0001',
        '[支出] 通信を切り替えた: 通信あり',
        '[支出] サーバーに反映された: id=fake-0001',
      ]);
    });

    test('サーバーに拒否されると、拒否のログが出る', () async {
      final logs = captureLogs();
      final repo = FakeExpenseRepository()..rejectWrites = true;

      final future = repo.add('u1', expense);
      await expectLater(future, throwsA(anything));

      expect(logs, contains('[支出] サーバーに拒否された: id=fake-0001（端末の中の変更を取り消す）'));
    });

    test('一覧の受け取りを始めると、最初の一覧と、変化のたびの一覧がログに出る', () async {
      final logs = captureLogs();
      final repo = FakeExpenseRepository();
      final subscription = repo.watchMonth('u1', december).listen((_) {});
      await pumpEventQueue();

      await repo.add('u1', expense);
      await pumpEventQueue();

      expect(logs, contains('[支出] 一覧の受け取りが始まった: uid=u1 2026-12'));
      expect(logs, contains('[支出] 一覧を流す（最初）: 2026-12 0件'));
      expect(logs, contains('[支出] 一覧を流す（変化があった）: 2026-12 1件'));
      await subscription.cancel();
    });
  });

  group('偽物の集計 API のログ', () {
    test('ログアウト中は、401 のログが出る', () async {
      final logs = captureLogs();
      final client = FakeSummaryApiClient(
        auth: FakeAuthRepository(),
        expenses: FakeExpenseRepository(),
      );

      await expectLater(
        client.fetchSummary(const YearMonth(2026, 12)),
        throwsA(anything),
      );

      expect(logs, [
        '[集計] fetchSummary を頼まれた: 2026-12',
        '[集計] 失敗: ログインしていない（401）',
      ]);
    });
  });
}
