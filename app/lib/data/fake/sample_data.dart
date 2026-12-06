import '../../models/category.dart';
import '../../models/expense.dart';

/// 画面を確かめるための、サンプルの支出。
///
/// [today] の月に8件、その前の月に3件。月の切り替えと、円グラフを確かめられる。
/// 日付は、どれも [today] より後にならない（未来の日付は登録できない決まりのため）。
List<Expense> buildSampleExpenses(DateTime today) {
  // (日, カテゴリ, 金額, メモ)。今月の「日」は、今日より後にならないように丸める。
  const thisMonth = [
    (1, Category.food, 850, 'ランチ'),
    (1, Category.transport, 3500, '定期券'),
    (2, Category.daily, 2300, '洗剤'),
    (4, Category.hobby, 1800, '映画'),
    (6, Category.food, 620, 'コンビニ'),
    (9, Category.other, 1500, ''),
    (13, Category.food, 1200, '夕食'),
    (18, Category.transport, 460, '電車'),
  ];
  const lastMonth = [
    (5, Category.food, 780, 'ランチ'),
    (15, Category.hobby, 4200, '本'),
    (25, Category.daily, 1500, '日用品'),
  ];

  return [
    for (final (day, category, amount, memo) in thisMonth)
      Expense(
        amount: amount,
        category: category,
        date: DateTime(
          today.year,
          today.month,
          day > today.day ? today.day : day,
        ),
        memo: memo,
      ),
    for (final (day, category, amount, memo) in lastMonth)
      // 月が 0 になる（1月の前）ときは、DateTime が前の年の12月に直してくれる。
      Expense(
        amount: amount,
        category: category,
        date: DateTime(today.year, today.month - 1, day),
        memo: memo,
      ),
  ];
}
