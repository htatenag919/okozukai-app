import 'category.dart';

/// カテゴリ1つぶんの合計。
class CategoryTotal {
  const CategoryTotal({required this.category, required this.amount});

  final Category category;

  /// 合計金額（円）。支出がなければ 0。
  final int amount;
}

/// 集計 API（`GET /summary?month=YYYY-MM`）の返事と同じ形。
///
/// 対応する要件: FR-SUM-01〜04、FR-API-01
class Summary {
  const Summary({
    required this.month,
    required this.total,
    required this.byCategory,
  });

  /// 集計した月。例: `"2026-12"`。
  final String month;

  /// 総合計（円）。
  final int total;

  /// カテゴリ別の合計。5カテゴリすべてを、[Category] の並び順で持つ
  /// （支出がないカテゴリは 0 円）。
  final List<CategoryTotal> byCategory;
}
