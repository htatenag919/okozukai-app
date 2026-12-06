import '../models/expense.dart';
import '../models/year_month.dart';

/// 支出の保存・読み取りの「約束」。
///
/// 偽物は `fake/fake_expense_repository.dart`、本物（Firestore）は C-04 で作る。
///
/// ## 書き込み（add / update / delete）の約束（詳細設計 5.9）
/// 返される [Future] は、**サーバーに届くまで終わらない**。通信がないと、
/// いつまでも終わらない。だから、画面の側は、この [Future] を**待たない**。
/// 呼んだ時点で、端末の中の一覧には反映される（まだ届いていない支出は
/// `isPending` が `true`）。サーバーに拒否されたときだけ、[Future] が
/// [ExpenseWriteFailure] で失敗する。
///
/// 対応する要件: FR-EXP-01〜05、FR-LIST-01
abstract interface class ExpenseRepository {
  /// [uid] のユーザーの、[month] の支出を、日付の新しい順に流す。
  ///
  /// 聞き始めるとすぐ現在の一覧が届き、そのあと、支出が変わるたびに届く
  /// （端末の中の変更も届く）。
  Stream<List<Expense>> watchMonth(String uid, YearMonth month);

  /// 支出を追加する。ID は、呼んだ時点で決まる（端末で作る）。
  Future<void> add(String uid, Expense expense);

  /// 支出を更新する。[Expense.id] が必要。
  Future<void> update(String uid, Expense expense);

  /// 支出を削除する。
  Future<void> delete(String uid, String id);
}

/// サーバーに書き込みを拒否された（ルール違反など）。ふつうは起きない。
class ExpenseWriteFailure implements Exception {
  const ExpenseWriteFailure(this.message);

  final String message;

  @override
  String toString() => 'ExpenseWriteFailure($message)';
}
