import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/year_month.dart';
import 'auth_providers.dart';

/// 「いま見ている月」を、アプリで1つだけ持つ。
///
/// - 最初は今月
/// - 一覧（S-04）と集計（S-06）の [MonthSelector] が、どちらもこの状態を読み書きする。
///   片方で月を変えると、もう片方も同じ月になる（詳細設計 5.7）
/// - ログイン中のユーザーが変わる（ログイン・ログアウト）と、今月に戻る。
///   次にログインした人が、前の人の月を引き継がないため（詳細設計 5.8）
///
/// このクラスの [state] は、選んでいる月（[YearMonth]）。
/// `state = ...` と代入すると、`ref.watch` している画面の `build()` が、もう一度動く。
///
/// 対応する要件: FR-LIST-04、FR-SUM-02
class SelectedMonthNotifier extends Notifier<YearMonth> {
  @override
  YearMonth build() {
    // ログイン中のユーザーの uid だけを見る。uid が変わったときだけ、この build() が
    // もう一度動いて、今月に戻る。uid 以外（読み込み中 → ログアウト中 など）が変わっても、
    // 月は戻らない。
    ref.watch(authStateProvider.select((authState) => authState.value?.uid));
    return YearMonth.now();
  }

  /// 前の月にする（1月の前は、前の年の12月）。
  void previous() {
    debugPrint('[SelectedMonth] 前月にする（いまは $state）');
    state = state.previous();
  }

  /// 次の月にする（12月の次は、次の年の1月）。
  void next() {
    debugPrint('[SelectedMonth] 翌月にする（いまは $state）');
    state = state.next();
  }
}

final selectedMonthProvider =
    NotifierProvider<SelectedMonthNotifier, YearMonth>(
      SelectedMonthNotifier.new,
      name: 'selectedMonthProvider', // ログ（LogProviderObserver）に出す名前
    );
