import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../models/category.dart';
import '../../models/summary.dart';

/// カテゴリごとの色。円グラフと凡例で、同じ色を使う。
///
/// 画面の見た目の決めごとなので、データの型（[Category]）ではなく、画面の層に置く。
const Map<Category, Color> categoryColors = {
  Category.food: Colors.orange,
  Category.daily: Colors.green,
  Category.transport: Colors.blue,
  Category.hobby: Colors.purple,
  Category.other: Colors.grey,
};

/// [amount] が [total] の何%かを、四捨五入した整数で返す。[total] が 0 なら 0。
///
/// 四捨五入するので、全カテゴリを足しても 100 にならないことがある（詳細設計 5.6 で許容）。
///
/// 対応する要件: FR-SUM-01
int percentOf(int amount, int total) {
  if (total == 0) {
    return 0;
  }
  return (amount * 100 / total).round();
}

/// 集計を描く円グラフ。1円以上のカテゴリだけを描く（詳細設計 5.6）。
///
/// 扇形の中には文字を出さない（小さい扇形で文字が重なるため）。
/// 名前・金額・割合は、凡例（集計画面）に出す。
///
/// 対応する要件: FR-SUM-01
class CategoryPieChart extends StatelessWidget {
  const CategoryPieChart({super.key, required this.byCategory});

  /// カテゴリ別の合計（0円のものが混ざっていてよい。描くときに除く）。
  final List<CategoryTotal> byCategory;

  @override
  Widget build(BuildContext context) {
    return PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 40,
        sections: [
          for (final item in byCategory)
            if (item.amount > 0)
              PieChartSectionData(
                value: item.amount.toDouble(),
                color: categoryColors[item.category],
                radius: 60,
                showTitle: false,
              ),
        ],
      ),
    );
  }
}
