import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/data/fake/fake_auth_repository.dart';
import 'package:okozukai_app/data/fake/fake_expense_repository.dart';
import 'package:okozukai_app/data/fake/fake_summary_api_client.dart';
import 'package:okozukai_app/data/summary_api_client.dart';
import 'package:okozukai_app/models/category.dart';
import 'package:okozukai_app/models/expense.dart';
import 'package:okozukai_app/models/year_month.dart';

const december = YearMonth(2026, 12);

Expense expense(Category category, int amount, {DateTime? date}) {
  return Expense(
    amount: amount,
    category: category,
    date: date ?? DateTime(2026, 12, 5),
  );
}

void main() {
  late FakeAuthRepository auth;
  late FakeExpenseRepository expenses;
  late FakeSummaryApiClient client;

  setUp(() async {
    auth = FakeAuthRepository();
    expenses = FakeExpenseRepository();
    client = FakeSummaryApiClient(auth: auth, expenses: expenses);
    await auth.signIn(
      FakeAuthRepository.sampleEmail,
      FakeAuthRepository.samplePassword,
    );
  });

  group('fetchSummary（FR-SUM-01〜04、FR-API-01）', () {
    test('カテゴリ別の合計と、総合計を返す', () async {
      expenses.seed(FakeAuthRepository.sampleUid, [
        expense(Category.food, 850),
        expense(Category.food, 1200),
        expense(Category.transport, 3500),
        expense(Category.daily, 2300),
      ]);

      final summary = await client.fetchSummary(december);

      expect(summary.month, '2026-12');
      expect(summary.total, 7850);
      expect(summary.byCategory.map((item) => (item.category, item.amount)), [
        (Category.food, 2050),
        (Category.daily, 2300),
        (Category.transport, 3500),
        (Category.hobby, 0),
        (Category.other, 0),
      ]);
    });

    test('5カテゴリすべてを、決まった順で返す（支出がなくても 0 円で入る）', () async {
      final summary = await client.fetchSummary(december);

      expect(summary.total, 0);
      expect(summary.byCategory.map((item) => item.category), Category.values);
      expect(summary.byCategory.every((item) => item.amount == 0), true);
    });

    test('選んだ月の支出だけを集計する', () async {
      expenses.seed(FakeAuthRepository.sampleUid, [
        expense(Category.food, 100),
        expense(Category.food, 5000, date: DateTime(2026, 11, 30)),
        expense(Category.food, 7000, date: DateTime(2027, 1, 1)),
      ]);

      final summary = await client.fetchSummary(december);

      expect(summary.total, 100);
    });

    test('他のユーザーの支出は、集計に入らない（FR-API-04）', () async {
      expenses.seed(FakeAuthRepository.sampleUid, [
        expense(Category.food, 100),
      ]);
      expenses.seed('someone-else', [expense(Category.food, 99999)]);

      final summary = await client.fetchSummary(december);

      expect(summary.total, 100);
    });

    test('まだ未送信の支出は、集計に入らない。届くと入る（詳細設計 5.9）', () async {
      expenses.setOffline(true);
      expenses.add(FakeAuthRepository.sampleUid, expense(Category.food, 300));
      await pumpEventQueue();

      expect((await client.fetchSummary(december)).total, 0);

      expenses.setOffline(false);
      await pumpEventQueue();

      expect((await client.fetchSummary(december)).total, 300);
    });
  });

  group('失敗（FR-API-02、NFR-UX-02）', () {
    test('ログアウト中は、401 の ApiFailure（ログインし直してください）', () async {
      await auth.signOut();

      await expectLater(
        client.fetchSummary(december),
        throwsA(
          isA<ApiFailure>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.message, 'message', 'ログインし直してください'),
        ),
      );
    });

    test('failing を true にすると、取得に失敗する（集計を取得できませんでした）', () async {
      client.failing = true;

      await expectLater(
        client.fetchSummary(december),
        throwsA(
          isA<ApiFailure>()
              .having((e) => e.statusCode, 'statusCode', isNull)
              .having((e) => e.message, 'message', '集計を取得できませんでした'),
        ),
      );
    });
  });
}
