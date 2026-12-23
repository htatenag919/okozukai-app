import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/auth_providers.dart';
import '../state/expense_providers.dart';
import '../state/selected_month_provider.dart';
import 'formatters.dart';
import 'widgets/expense_tile.dart';
import 'widgets/month_selector.dart';

/// 上のメニューで選べること。
enum _MenuAction { logout }

/// S-04 一覧画面。選んだ月の支出を、日付の新しい順に並べる。
///
/// 上から、メニュー（ログアウト）、月の切り替え（[MonthSelector]）、月の合計、支出の一覧。
/// - 0件のときは「まだ記録がありません」（合計は 0円）
/// - 読み込み中は、一覧の場所にインジケーター
/// - まだサーバーに届いていない支出には「未送信」の印（[ExpenseTile]）
///
/// まだ作っていないもの: ＋ボタンと行のタップ（S-05 は A-11、A-12）、
/// エラー表示（ErrorView は A-13。いまは短い文字だけ）。
///
/// 対応する要件: FR-LIST-01〜04、FR-AUTH-04（ログアウト）
class ExpenseListPage extends ConsumerWidget {
  const ExpenseListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ref.watch: 選んだ月・一覧・合計のどれかが変わると、この build() がもう一度動く。
    final month = ref.watch(selectedMonthProvider);
    final expenses = ref.watch(expenseListProvider);
    final total = ref.watch(monthTotalProvider);
    debugPrint('[画面] ExpenseListPage の build（選んだ月: $month、合計: $total円）');

    return Scaffold(
      appBar: AppBar(
        title: const Text('おこづかい帳'),
        actions: [
          PopupMenuButton<_MenuAction>(
            key: const Key('menuButton'),
            onSelected: (action) {
              switch (action) {
                case _MenuAction.logout:
                  debugPrint('[画面] メニューの「ログアウト」が選ばれた');
                  // ログイン状態が変わると、app.dart が、ログイン画面に切り替える。
                  ref.read(authControllerProvider.notifier).signOut();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: _MenuAction.logout, child: Text('ログアウト')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          MonthSelector(
            month: month,
            onPrevious: () {
              debugPrint('[画面] 一覧の「前の月」が押された');
              ref.read(selectedMonthProvider.notifier).previous();
            },
            onNext: () {
              debugPrint('[画面] 一覧の「次の月」が押された');
              ref.read(selectedMonthProvider.notifier).next();
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              '合計 ${formatYen(total)}',
              key: const Key('monthTotal'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          Expanded(
            // when: 「読み込み中 / データあり / エラー」のどれかに合わせて、出すものを選ぶ。
            child: expenses.when(
              loading: () => const Center(
                child: CircularProgressIndicator(key: Key('listLoading')),
              ),
              // 【仮】エラー表示（ErrorView と「再読み込み」）は A-13 で作る。
              error: (error, stackTrace) =>
                  const Center(child: Text('一覧を取得できませんでした')),
              data: (list) => list.isEmpty
                  ? const Center(child: Text('まだ記録がありません'))
                  : ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (context, index) =>
                          ExpenseTile(expense: list[index]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
