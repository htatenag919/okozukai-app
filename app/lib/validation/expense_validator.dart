import '../models/category.dart';

/// 支出の入力チェック。
///
/// どのチェックも、問題があればエラー文言（[String]）を返し、
/// 問題がなければ `null` を返す。文言は詳細設計 4.1 の表のとおりに固定する。
///
/// 対応する要件: FR-EXP-02（必須項目が空、またはルール外の値では保存できない）
class ExpenseValidator {
  const ExpenseValidator();

  /// 金額の下限・上限（円）。
  static const int minAmount = 1;
  static const int maxAmount = 999999;

  /// メモの最大文字数。
  static const int maxMemoLength = 50;

  /// 金額の入力文字列をチェックする。
  ///
  /// 前後の空白は無視する。半角の数字だけを整数として受け付ける
  /// （全角の数字、小数、カンマ、`+5`、`0x10` などは「整数でない」）。
  String? validateAmount(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return '金額を入力してください';
    }
    // int.tryParse だけだと、`+5` や `0x10`（16進数）まで数字として通ってしまう。
    // 先に、「半角の数字だけ（先頭のマイナスは可）」の形かを確かめる。
    if (!RegExp(r'^-?\d+$').hasMatch(trimmed)) {
      return '金額は整数で入力してください';
    }
    final value = int.tryParse(trimmed);
    // 数字だけなのに変換できないのは、大きすぎて整数に入らないとき。
    if (value == null || value < minAmount || value > maxAmount) {
      return '金額は1〜999,999円で入力してください';
    }
    return null;
  }

  /// カテゴリが選ばれているかをチェックする。
  String? validateCategory(Category? category) {
    if (category == null) {
      return 'カテゴリを選んでください';
    }
    return null;
  }

  /// 日付が、今日より後（未来）でないかをチェックする。
  ///
  /// [today] は、比べる基準の「今日」。画面からは `DateTime.now()` を渡す
  /// （テストでは、決まった日付を渡して確かめる）。
  /// 日付だけを比べ、時刻は見ない。
  String? validateDate(DateTime date, DateTime today) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    final todayOnly = DateTime(today.year, today.month, today.day);
    if (dateOnly.isAfter(todayOnly)) {
      return '未来の日付は選べません';
    }
    return null;
  }

  /// メモが50文字以内かをチェックする（空でもよい）。
  ///
  /// 文字数は、Unicode のコードポイント（`runes`）で数える。
  /// `text.length` だと、絵文字が2文字ぶんに数えられてしまう。
  String? validateMemo(String text) {
    if (text.runes.length > maxMemoLength) {
      return 'メモは50文字以内で入力してください';
    }
    return null;
  }
}
