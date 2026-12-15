import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/selected_month_provider.dart';
import 'widgets/month_selector.dart';

/// 【仮】S-06 集計画面。
///
/// 今は、月の切り替え（[MonthSelector]）だけが本物で、中身は仮の文字だけ。
/// 選んだ月の円グラフは、A-09（feature/summary-page）で作る。
///
/// 対応する要件: FR-SUM-02（月の切り替え）。FR-SUM-01、03、04 は A-09 で対応する
class SummaryPage extends ConsumerWidget {
  const SummaryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 一覧と同じ `selectedMonthProvider` を見る。どちらで月を変えても、同じ月になる。
    final month = ref.watch(selectedMonthProvider);
    debugPrint('[画面] SummaryPage の build（仮の集計画面、選んだ月: $month）');

    return Scaffold(
      appBar: AppBar(title: const Text('おこづかい帳')),
      body: Column(
        children: [
          MonthSelector(
            month: month,
            onPrevious: () {
              debugPrint('[画面] 集計の「前の月」が押された');
              ref.read(selectedMonthProvider.notifier).previous();
            },
            onNext: () {
              debugPrint('[画面] 集計の「次の月」が押された');
              ref.read(selectedMonthProvider.notifier).next();
            },
          ),
          const Expanded(child: Center(child: Text('集計（仮の画面）'))),
        ],
      ),
    );
  }
}
