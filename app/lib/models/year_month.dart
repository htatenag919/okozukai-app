/// 年と月（例: 2026年12月）。
///
/// 一覧と集計の「選んだ月」に使う。
/// 対応する要件: FR-LIST-04、FR-SUM-02（前月・翌月の切り替え）
class YearMonth {
  /// [month] は 1〜12。範囲外のときは、開発中（デバッグ実行）にエラーで気づける。
  const YearMonth(this.year, this.month)
    : assert(month >= 1 && month <= 12, 'month は 1〜12 です');

  /// 日付から、その日が含まれる年月を作る。
  factory YearMonth.fromDate(DateTime date) => YearMonth(date.year, date.month);

  /// 今月。
  factory YearMonth.now() => YearMonth.fromDate(DateTime.now());

  /// `"2026-12"` の形式の文字列から作る。
  ///
  /// 形式が違うとき（`"2026-1"`、`"abc"`、`"2026-13"` など）は
  /// [FormatException] を投げる。
  factory YearMonth.parse(String text) {
    final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(text);
    if (match == null) {
      throw FormatException('YYYY-MM の形式ではありません', text);
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    if (month < 1 || month > 12) {
      throw FormatException('月は 1〜12 で指定してください', text);
    }
    return YearMonth(year, month);
  }

  final int year;
  final int month;

  /// 前の月。1月の前は、前の年の12月。
  YearMonth previous() =>
      month == 1 ? YearMonth(year - 1, 12) : YearMonth(year, month - 1);

  /// 次の月。12月の次は、次の年の1月。
  YearMonth next() =>
      month == 12 ? YearMonth(year + 1, 1) : YearMonth(year, month + 1);

  /// 月初の日付の文字列。例: `"2026-12-01"`。
  ///
  /// 月の取り出しは「`startDate()` 以上、`endDateExclusive()` より前」で行う。
  String startDate() => '$this-01';

  /// 翌月初の日付の文字列。例: `"2027-01-01"`（この日は含まない）。
  String endDateExclusive() => '${next()}-01';

  /// `"2026-12"` の形式。月は2桁にそろえる。
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is YearMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);
}
