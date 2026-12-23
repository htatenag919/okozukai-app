import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/expense.dart';

/// 金額を、画面に出す形にする。例: `12800` → `12,800円`。
///
/// 対応する要件: FR-LIST-01、FR-LIST-02
String formatYen(int amount) => '${NumberFormat('#,###').format(amount)}円';

/// 一覧の1行（支出1件）。
///
/// 左から、日付（`MM/dd`）、カテゴリ名（その下にメモ。なければ出さない）、金額。
/// まだサーバーに届いていない支出（[Expense.isPending]）は、金額の下に
/// 小さく「未送信」と出す（詳細設計 5.4、5.9）。
///
/// 行をタップして編集する動きは、S-05（A-12）を作るときに足す。
///
/// 対応する要件: FR-LIST-01、FR-EXP-05
class ExpenseTile extends StatelessWidget {
  const ExpenseTile({super.key, required this.expense});

  final Expense expense;

  static final DateFormat _dateFormat = DateFormat('MM/dd');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Text(_dateFormat.format(expense.date)),
      title: Text(expense.category.label),
      subtitle: expense.memo.isEmpty ? null : Text(expense.memo),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(formatYen(expense.amount), style: theme.textTheme.titleMedium),
          if (expense.isPending)
            Text(
              '未送信',
              key: const Key('pendingMark'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
        ],
      ),
    );
  }
}
