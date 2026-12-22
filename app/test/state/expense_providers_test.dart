import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/data/fake/fake_expense_repository.dart';
import 'package:okozukai_app/models/app_user.dart';
import 'package:okozukai_app/models/category.dart';
import 'package:okozukai_app/models/expense.dart';
import 'package:okozukai_app/models/year_month.dart';
import 'package:okozukai_app/state/auth_providers.dart';
import 'package:okozukai_app/state/expense_providers.dart';
import 'package:okozukai_app/state/repository_providers.dart';
import 'package:okozukai_app/state/selected_month_provider.dart';

/// 選んだ月を、2026年12月に固定する（今月だと、テストの結果が日によって変わるため）。
class _December2026 extends SelectedMonthNotifier {
  @override
  YearMonth build() => const YearMonth(2026, 12);
}

const _user = AppUser(uid: 'u1', email: 'test@example.com');

Expense _expense(int month, int day, int amount, {String memo = ''}) => Expense(
  amount: amount,
  category: Category.food,
  date: DateTime(2026, month, day),
  memo: memo,
);

void main() {
  late FakeExpenseRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeExpenseRepository();
    repository.seed('u1', [
      _expense(12, 1, 1000, memo: '1日'),
      _expense(12, 15, 2500, memo: '15日'),
      _expense(12, 8, 300, memo: '8日'),
      _expense(11, 30, 9999, memo: '先月'),
    ]);
    // 別のユーザーの支出は、見えない。
    repository.seed('u2', [_expense(12, 2, 777, memo: '他人')]);
    container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(_user)),
        expenseRepositoryProvider.overrideWithValue(repository),
        selectedMonthProvider.overrideWith(_December2026.new),
      ],
    );
    addTearDown(container.dispose);
    // 聞いている人がいないと、届いた値が残らない。画面の代わりに、聞いておく。
    container.listen(authStateProvider, (_, _) {});
    container.listen(expenseListProvider, (_, _) {});
  });

  /// 届くのを待ってから、いまの一覧を返す。
  /// （ログイン状態が届く → 一覧を取り直す → 一覧が届く、の順に動く）
  Future<List<Expense>> loadList() async {
    await pumpEventQueue();
    return container.read(expenseListProvider).requireValue;
  }

  group('expenseListProvider（FR-LIST-01、FR-LIST-04）', () {
    test('選んだ月の支出だけが、日付の新しい順に並ぶ', () async {
      final list = await loadList();

      expect(list.map((e) => e.memo), ['15日', '8日', '1日']);
    });

    test('月を切り替えると、その月の一覧に変わる', () async {
      await loadList();

      container.read(selectedMonthProvider.notifier).previous();
      final list = await loadList();

      expect(list.map((e) => e.memo), ['先月']);
    });

    test('ほかのユーザーの支出は入らない', () async {
      final list = await loadList();

      expect(list.any((e) => e.memo == '他人'), isFalse);
    });

    test('支出が0件の月は、空の一覧になる', () async {
      await loadList();

      container.read(selectedMonthProvider.notifier).next(); // 2027年1月
      final list = await loadList();

      expect(list, isEmpty);
    });
  });

  group('monthTotalProvider（FR-LIST-02、FR-LIST-03）', () {
    test('選んだ月の金額の合計になる（ほかの月は入らない）', () async {
      await loadList();

      expect(container.read(monthTotalProvider), 1000 + 2500 + 300);
    });

    test('月を切り替えると、その月の合計に変わる', () async {
      await loadList();

      container.read(selectedMonthProvider.notifier).previous();
      await loadList();

      expect(container.read(monthTotalProvider), 9999);
    });

    test('0件のときは 0', () async {
      await loadList();

      container.read(selectedMonthProvider.notifier).next(); // 2027年1月
      await loadList();

      expect(container.read(monthTotalProvider), 0);
    });

    test('読み込み中は 0', () {
      // まだ何も受け取っていない。
      expect(container.read(monthTotalProvider), 0);
    });
  });
}
