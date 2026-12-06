import '../models/summary.dart';
import '../models/year_month.dart';

/// 集計 API（`GET /summary?month=YYYY-MM`）を呼ぶ「約束」。
///
/// 偽物は `fake/fake_summary_api_client.dart`、本物は D-01 で作る。
///
/// 対応する要件: FR-SUM-04
abstract interface class SummaryApiClient {
  /// [month] の、カテゴリ別の合計を取る。失敗したら [ApiFailure]。
  Future<Summary> fetchSummary(YearMonth month);
}

/// 集計 API の失敗。
class ApiFailure implements Exception {
  const ApiFailure(this.message, {this.statusCode});

  /// 画面に出せる日本語の文言（詳細設計 5.6）。
  final String message;

  /// API が返したステータスコード（401 など）。通信できなかったときは `null`。
  final int? statusCode;

  /// ログインし直しが必要（トークンがない・無効）。
  static const unauthorized = ApiFailure('ログインし直してください', statusCode: 401);

  /// それ以外の失敗。
  static const failed = ApiFailure('集計を取得できませんでした');

  @override
  String toString() => 'ApiFailure($message, $statusCode)';
}
