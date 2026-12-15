import 'package:flutter/material.dart';

import 'expense_list_page.dart';
import 'summary_page.dart';

/// ログイン後の画面の骨組み。下のタブ（一覧 / 集計）で、2つの画面を切り替える。
///
/// - 「一覧」タブ: S-04 一覧画面（A-08 で本物にする。今は仮の画面）
/// - 「集計」タブ: S-06 集計画面（A-09 で本物にする。今は仮の画面）
///
/// どのタブを選んでいるかは、この画面だけが知っていればよいので、
/// Riverpod の棚には入れず、State（`_selectedIndex`）に持たせている。
///
/// 対応する要件: FR-AUTH-04（ログアウトは、一覧画面の上のメニューにある）
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// 選んでいるタブ（0: 一覧、1: 集計）。
  int _selectedIndex = 0;

  static const _tabNames = ['一覧', '集計'];

  void _onTabSelected(int index) {
    debugPrint('[画面] タブを選んだ: ${_tabNames[index]}');
    // setState: 値を変えて、build() をもう一度動かす（画面を描き直す）。
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('[画面] HomeShell の build（選んでいるタブ: ${_tabNames[_selectedIndex]}）');

    return Scaffold(
      // IndexedStack: 2つの画面を重ねておいて、選んだ1つだけを見せる。
      // タブを切り替えても、見ていない画面の状態（スクロール位置など）が消えない。
      body: IndexedStack(
        index: _selectedIndex,
        children: const [ExpenseListPage(), SummaryPage()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onTabSelected,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.list_alt), label: '一覧'),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            label: '集計',
          ),
        ],
      ),
    );
  }
}
