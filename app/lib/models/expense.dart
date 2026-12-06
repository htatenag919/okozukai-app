import 'package:intl/intl.dart';

import 'category.dart';

/// 支出1件。
///
/// Firestore の `users/{uid}/expenses/{id}` に保存する形と、相互に変換できる。
/// 対応する要件: FR-EXP-01〜05、FR-LIST-01
class Expense {
  const Expense({
    this.id,
    required this.amount,
    required this.category,
    required this.date,
    this.memo = '',
    this.isPending = false,
  });

  /// Firestore に保存されたデータ（[data]）から作る。
  ///
  /// [id] はドキュメントの ID。[isPending] は、まだサーバーに届いていない
  /// （端末の中にだけある）ときに `true`（詳細設計 5.9）。
  ///
  /// 詳細設計では `fromFirestore(doc)` と書いたが、doc は Firestore パッケージの
  /// 型なので、ここでは Map を受け取る。doc から Map を取り出す処理は、
  /// 本物の ExpenseRepository（C-04）で行う。
  factory Expense.fromFirestore(
    String id,
    Map<String, Object?> data, {
    bool isPending = false,
  }) {
    return Expense(
      id: id,
      amount: data['amount'] as int,
      category: Category.fromKey(data['category'] as String),
      date: _dateFormat.parseStrict(data['date'] as String),
      memo: data['memo'] as String,
      isPending: isPending,
    );
  }

  /// 日付の保存形式。`2026-01-05` のように、月と日を2桁にそろえる。
  static final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');

  /// Firestore のドキュメント ID。新規作成前は `null`。
  final String? id;

  /// 金額（円）。1〜999,999（チェックは ExpenseValidator が行う）。
  final int amount;

  final Category category;

  /// 日付。日付だけを使い、時刻は見ない。
  final DateTime date;

  /// メモ。なければ空文字。
  final String memo;

  /// まだサーバーに届いていないときは `true`。Firestore には保存しない。
  final bool isPending;

  /// Firestore に保存する形。`id` と `isPending` は含めない。
  Map<String, Object> toFirestore() => {
    'amount': amount,
    'category': category.key,
    'date': _dateFormat.format(date),
    'memo': memo,
  };

  @override
  bool operator ==(Object other) =>
      other is Expense &&
      other.id == id &&
      other.amount == amount &&
      other.category == category &&
      other.date == date &&
      other.memo == memo &&
      other.isPending == isPending;

  @override
  int get hashCode => Object.hash(id, amount, category, date, memo, isPending);
}
