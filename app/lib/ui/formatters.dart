import 'package:intl/intl.dart';

/// 金額を、画面に出す形にする。例: `12800` → `12,800円`。
///
/// 一覧（S-04）の行と合計、集計（S-06）の凡例で使う。
///
/// 対応する要件: FR-LIST-01、FR-LIST-02、FR-SUM-01
String formatYen(int amount) => '${NumberFormat('#,###').format(amount)}円';
