import 'package:flutter/material.dart';

import '../../models/year_month.dart';

/// 「＜ 2026年12月 ＞」の、前月・翌月を切り替える部品。
///
/// この部品自身は、月を覚えない。表示する月 [month] と、ボタンが押されたときに
/// 呼ぶ関数（[onPrevious]、[onNext]）を、使う側（一覧・集計の画面）から受け取る。
/// 月を持っているのは `selectedMonthProvider`。
///
/// 対応する要件: FR-LIST-04、FR-SUM-02
class MonthSelector extends StatelessWidget {
  const MonthSelector({
    super.key,
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final YearMonth month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// 画面に出す文字。月は、0 を付けない（例: 2026年1月）。
  static String labelOf(YearMonth month) => '${month.year}年${month.month}月';

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          key: const Key('previousMonthButton'),
          icon: const Icon(Icons.chevron_left),
          tooltip: '前の月',
          onPressed: onPrevious,
        ),
        Text(
          labelOf(month),
          key: const Key('monthLabel'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        IconButton(
          key: const Key('nextMonthButton'),
          icon: const Icon(Icons.chevron_right),
          tooltip: '次の月',
          onPressed: onNext,
        ),
      ],
    );
  }
}
