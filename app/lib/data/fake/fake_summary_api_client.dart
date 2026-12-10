import 'package:flutter/foundation.dart' show debugPrint;

import '../../models/category.dart';
import '../../models/summary.dart';
import '../../models/year_month.dart';
import '../auth_repository.dart';
import '../summary_api_client.dart';
import 'fake_expense_repository.dart';

/// 集計 API の偽物（メモリ上で動く）。
///
/// 本物の API は、サーバーに届いた支出を集計する。偽物も同じように、
/// [FakeExpenseRepository] の**サーバーに届いた支出だけ**を、カテゴリ別に合計する
/// （まだ未送信の支出は入らない。詳細設計 5.9）。
class FakeSummaryApiClient implements SummaryApiClient {
  FakeSummaryApiClient({
    required this.auth,
    required this.expenses,
    this.delay = Duration.zero,
  });

  /// 誰がログインしているか（本物の API では、ID トークンから分かる）。
  final AuthRepository auth;

  /// サーバーに届いた支出の置き場所。
  final FakeExpenseRepository expenses;

  /// 通信にかかる時間（のつもり）。
  final Duration delay;

  /// `true` にすると、取得に失敗する（エラー表示の確認用）。
  bool failing = false;

  @override
  Future<Summary> fetchSummary(YearMonth month) async {
    debugPrint('[集計] fetchSummary を頼まれた: $month');
    await Future<void>.delayed(delay);
    final user = auth.currentUser;
    if (user == null) {
      debugPrint('[集計] 失敗: ログインしていない（401）');
      throw ApiFailure.unauthorized; // 本物の API が、トークンなしで返す 401
    }
    if (failing) {
      debugPrint('[集計] 失敗: failing = true');
      throw ApiFailure.failed;
    }

    final confirmed = expenses.confirmedExpenses(user.uid, month);
    // 5カテゴリすべてを、Category の並び順で。支出がないカテゴリは 0 円。
    final byCategory = [
      for (final category in Category.values)
        CategoryTotal(
          category: category,
          amount: confirmed
              .where((expense) => expense.category == category)
              .fold(0, (sum, expense) => sum + expense.amount),
        ),
    ];
    final summary = Summary(
      month: month.toString(),
      total: byCategory.fold(0, (sum, item) => sum + item.amount),
      byCategory: byCategory,
    );
    debugPrint(
      '[集計] 集計を返す: $month 合計=${summary.total}円（サーバーに反映済みの${confirmed.length}件）',
    );
    return summary;
  }
}
