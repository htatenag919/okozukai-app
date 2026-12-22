import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/auth_providers.dart';
import '../state/selected_month_provider.dart';
import 'widgets/month_selector.dart';

/// 上のメニューで選べること。
enum _MenuAction { logout }

/// 【仮】S-04 一覧画面。
///
/// 今は、上のメニュー（ログアウト）と、月の切り替え（[MonthSelector]）だけが本物で、
/// 中身は仮の文字だけ。月ごとの一覧と合計は、A-08（feature/expense-list）で作る。
///
/// 対応する要件: FR-AUTH-04（ログアウト）、FR-LIST-04（月の切り替え）
class ExpenseListPage extends ConsumerWidget {
  const ExpenseListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ref.watch: 選んだ月が変わると、この build() がもう一度動く。
    final month = ref.watch(selectedMonthProvider);
    debugPrint('[画面] ExpenseListPage の build（仮の一覧画面、選んだ月: $month）');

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
          const Expanded(child: Center(child: Text('一覧（仮の画面）'))),
        ],
      ),
    );
  }
}
