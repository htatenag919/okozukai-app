import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/summary_api_client.dart';
import '../models/summary.dart';
import '../state/selected_month_provider.dart';
import '../state/summary_providers.dart';
import 'formatters.dart';
import 'widgets/category_pie_chart.dart';
import 'widgets/month_selector.dart';

/// S-06 集計画面。選んだ月の、カテゴリ別の合計を、円グラフと凡例で見せる。
///
/// 上から、月の切り替え（[MonthSelector]）、円グラフ、合計、凡例（名前・金額・割合）。
/// - 総合計が 0 のときは、グラフの代わりに「データがありません」
/// - 通信中は、インジケーター。月を切り替えた直後は、前の月のグラフを出さない
/// - 円グラフと凡例は、1円以上のカテゴリだけ
///
/// まだ作っていないもの: エラー表示（ErrorView と「再読み込み」は A-13。いまは文言だけ）。
///
/// 対応する要件: FR-SUM-01〜04
class SummaryPage extends ConsumerWidget {
  const SummaryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 一覧と同じ `selectedMonthProvider` を見る。どちらで月を変えても、同じ月になる。
    final month = ref.watch(selectedMonthProvider);
    final summary = ref.watch(summaryProvider);
    debugPrint(
      '[画面] SummaryPage の build（選んだ月: $month、集計: ${_describe(summary)}）',
    );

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
          Expanded(
            // when: 「読み込み中 / データあり / エラー」のどれかに合わせて、出すものを選ぶ。
            // 月を切り替えた直後は「読み込み中」になる（前の月のグラフは出さない）。
            // 集計タブを選んで取り直している間は、いまのグラフを出したまま、届いたら入れ替わる。
            child: summary.when(
              loading: () => const Center(
                child: CircularProgressIndicator(key: Key('summaryLoading')),
              ),
              // 【仮】エラー表示（ErrorView と「再読み込み」）は A-13 で作る。
              error: (error, stackTrace) {
                debugPrint('[画面] 集計の取得に失敗: $error');
                final message = error is ApiFailure
                    ? error.message
                    : ApiFailure.failed.message;
                return Center(child: Text(message));
              },
              data: (data) => data.total == 0
                  ? const Center(child: Text('データがありません'))
                  : _SummaryView(summary: data),
            ),
          ),
        ],
      ),
    );
  }

  /// ログに出す、集計の状態の短い説明。
  static String _describe(AsyncValue<Summary> summary) {
    if (summary.isLoading) return '読み込み中';
    if (summary.hasError) return 'エラー';
    return '合計 ${summary.value?.total}円';
  }
}

/// 円グラフと、合計と、凡例（総合計が 1円以上のとき）。
class _SummaryView extends StatelessWidget {
  const _SummaryView({required this.summary});

  final Summary summary;

  @override
  Widget build(BuildContext context) {
    final items = summary.byCategory.where((item) => item.amount > 0);
    return ListView(
      children: [
        SizedBox(
          height: 220,
          child: CategoryPieChart(byCategory: summary.byCategory),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            '合計 ${formatYen(summary.total)}',
            key: const Key('summaryTotal'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        for (final item in items)
          _LegendRow(
            item: item,
            percent: percentOf(item.amount, summary.total),
          ),
      ],
    );
  }
}

/// 凡例の1行: 色の印、カテゴリ名、金額、割合。
class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.item, required this.percent});

  final CategoryTotal item;
  final int percent;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: Key('legend_${item.category.key}'),
      leading: CircleAvatar(
        radius: 8,
        backgroundColor: categoryColors[item.category],
      ),
      title: Text(item.category.label),
      trailing: Text(
        '${formatYen(item.amount)}（$percent%）',
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}
