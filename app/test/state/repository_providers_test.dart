import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/data/fake/fake_auth_repository.dart';
import 'package:okozukai_app/data/fake/fake_expense_repository.dart';
import 'package:okozukai_app/data/fake/fake_summary_api_client.dart';
import 'package:okozukai_app/state/repository_providers.dart';

void main() {
  group('repository_providers', () {
    test('overrides で入れた偽物が、そのまま読める（main.dart と同じ使い方）', () {
      final auth = FakeAuthRepository();
      final expenses = FakeExpenseRepository();
      final summary = FakeSummaryApiClient(auth: auth, expenses: expenses);

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          expenseRepositoryProvider.overrideWithValue(expenses),
          summaryApiClientProvider.overrideWithValue(summary),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(authRepositoryProvider), same(auth));
      expect(container.read(expenseRepositoryProvider), same(expenses));
      expect(container.read(summaryApiClientProvider), same(summary));
    });

    test('overrides を入れ忘れると、読んだときにエラーで気づける', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(() => container.read(authRepositoryProvider), throwsA(anything));
      expect(
        () => container.read(expenseRepositoryProvider),
        throwsA(anything),
      );
      expect(() => container.read(summaryApiClientProvider), throwsA(anything));
    });
  });
}
