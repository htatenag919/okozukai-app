import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/expense.dart';
import 'auth_providers.dart';
import 'repository_providers.dart';
import 'selected_month_provider.dart';

/// 選んだ月の支出の一覧（日付の新しい順）。
///
/// - 一覧は、データ取得の層（[ExpenseRepository]）の `watchMonth` が流してくる。
///   支出が変わるたびに新しい一覧が届くので、保存・削除すると、画面が自動で更新される
/// - 月（[selectedMonthProvider]）かユーザーが変わると、この Provider が作り直されて、
///   新しい月の一覧を取り直す
/// - ログアウト中（uid がない）は、空の一覧にする。ふつうは、一覧の画面が出ていないので見えない
///
/// [AsyncValue] の3つの状態（読み込み中 / データあり / エラー）は、`authStateProvider` と同じ。
///
/// 対応する要件: FR-LIST-01、FR-LIST-04
final expenseListProvider = StreamProvider<List<Expense>>((ref) {
  // uid だけを見る。uid が変わったときだけ、取り直す。
  final uid = ref.watch(authStateProvider.select((state) => state.value?.uid));
  final month = ref.watch(selectedMonthProvider);
  if (uid == null) {
    return Stream.value(const <Expense>[]);
  }
  return ref.watch(expenseRepositoryProvider).watchMonth(uid, month);
}, name: 'expenseListProvider'); // ログ（LogProviderObserver）に出す名前

/// 選んだ月の合計金額（円）。[expenseListProvider] の金額を足す。
///
/// 0件のとき、読み込み中、エラーのときは 0。
///
/// 対応する要件: FR-LIST-02、FR-LIST-03（0件のとき合計は 0円）
final monthTotalProvider = Provider<int>((ref) {
  final expenses = ref.watch(expenseListProvider).value ?? const <Expense>[];
  return expenses.fold(0, (sum, expense) => sum + expense.amount);
}, name: 'monthTotalProvider');
