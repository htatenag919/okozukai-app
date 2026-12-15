import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/data/fake/fake_auth_repository.dart';
import 'package:okozukai_app/models/year_month.dart';
import 'package:okozukai_app/state/auth_providers.dart';
import 'package:okozukai_app/state/repository_providers.dart';
import 'package:okozukai_app/state/selected_month_provider.dart';

void main() {
  late FakeAuthRepository auth;
  late ProviderContainer container;

  setUp(() {
    auth = FakeAuthRepository();
    container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
    );
    addTearDown(container.dispose);
  });

  SelectedMonthNotifier notifier() =>
      container.read(selectedMonthProvider.notifier);
  YearMonth selected() => container.read(selectedMonthProvider);

  group('月の切り替え（FR-LIST-04、FR-SUM-02）', () {
    test('最初は、今月', () {
      expect(selected(), YearMonth.now());
    });

    test('previous で前月、next で翌月になる', () {
      final now = YearMonth.now();

      notifier().previous();
      expect(selected(), now.previous());

      notifier().next();
      notifier().next();
      expect(selected(), now.next());
    });

    test('境界値: 1月の前は、前の年の12月', () {
      final now = YearMonth.now();
      // 今月が何月でも、今月の月の数だけ戻ると、前の年の12月になる
      for (var i = 0; i < now.month; i++) {
        notifier().previous();
      }

      expect(selected(), YearMonth(now.year - 1, 12));

      notifier().next();
      expect(selected(), YearMonth(now.year, 1));
    });

    test('境界値: 12月の次は、次の年の1月', () {
      final now = YearMonth.now();
      // 今月から12月までは (12 - 今月) 回、もう1回で、次の年の1月になる
      for (var i = 0; i < 12 - now.month; i++) {
        notifier().next();
      }
      expect(selected(), YearMonth(now.year, 12));

      notifier().next();
      expect(selected(), YearMonth(now.year + 1, 1));
    });

    test('月を変えると、見ている人（listen）に知らせる', () {
      final seen = <YearMonth>[];
      final subscription = container.listen(
        selectedMonthProvider,
        (_, next) => seen.add(next),
      );
      addTearDown(subscription.close);
      final now = YearMonth.now();

      notifier().previous();
      notifier().next();

      expect(seen, [now.previous(), now]);
    });
  });

  group('ログインするユーザーが変わったとき（詳細設計 5.8）', () {
    Future<void> signIn() async {
      await container
          .read(authControllerProvider.notifier)
          .signIn(
            FakeAuthRepository.sampleEmail,
            FakeAuthRepository.samplePassword,
          );
      await pumpEventQueue();
    }

    test('ログアウトすると、月が今月に戻る', () async {
      final subscription = container.listen(authStateProvider, (_, _) {});
      addTearDown(subscription.close);
      await pumpEventQueue();
      await signIn();
      notifier().previous();
      expect(selected(), YearMonth.now().previous());

      await container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();

      expect(selected(), YearMonth.now());
    });

    test('ログインしたときも、今月に戻る（前の人の月を引き継がない）', () async {
      final subscription = container.listen(authStateProvider, (_, _) {});
      addTearDown(subscription.close);
      await pumpEventQueue(); // ログアウト中（uid なし）の状態が分かる
      notifier().next();
      expect(selected(), YearMonth.now().next());

      await signIn();

      expect(selected(), YearMonth.now());
    });

    test('ユーザーが同じなら、月は戻らない（読み込み中 → ログアウト中 でも戻らない）', () async {
      final subscription = container.listen(authStateProvider, (_, _) {});
      addTearDown(subscription.close);
      // まだログイン状態が分からない（読み込み中）うちに、月を変える
      notifier().previous();

      await pumpEventQueue(); // 読み込み中 → ログアウト中（uid は、どちらも「なし」）

      expect(selected(), YearMonth.now().previous());
    });
  });
}
