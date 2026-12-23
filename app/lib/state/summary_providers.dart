import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/category.dart';
import '../models/summary.dart';
import 'auth_providers.dart';
import 'repository_providers.dart';
import 'selected_month_provider.dart';

/// 選んだ月の、カテゴリ別の集計（集計 API の結果）。
///
/// - 月（[selectedMonthProvider]）かユーザーが変わると、作り直されて、API から取り直す
/// - 集計タブを選ぶたびにも取り直す。`HomeShell` が `ref.invalidate(summaryProvider)` を呼ぶ
///   （詳細設計 5.6。一覧で足した支出を、集計に反映させるため）
/// - ログアウト中（uid がない）は、API を呼ばずに、合計 0 の集計にする
///   （別の人でログインし直したとき、前の人の集計を出さないため。詳細設計 5.8 と同じ考え方）
///
/// 失敗すると、[AsyncValue] がエラーになり、中身は `ApiFailure`（画面に出せる文言つき）。
///
/// 対応する要件: FR-SUM-02、FR-SUM-04
final summaryProvider = FutureProvider<Summary>(
  (ref) {
    final uid = ref.watch(
      authStateProvider.select((state) => state.value?.uid),
    );
    final month = ref.watch(selectedMonthProvider);
    if (uid == null) {
      return Summary(
        month: month.toString(),
        total: 0,
        byCategory: [
          for (final category in Category.values)
            CategoryTotal(category: category, amount: 0),
        ],
      );
    }
    return ref.watch(summaryApiClientProvider).fetchSummary(month);
  },
  // Riverpod 3 は、失敗した provider を、自動で最大10回まで取り直す（その間は読み込み中のまま）。
  // 集計 API の失敗（401 や通信なし）は、すぐ取り直しても直らないので、自動の取り直しはしない。
  // すぐエラーを出し、取り直しは、ユーザーの操作（タブを選ぶ。A-13 の「再読み込み」）で行う。
  retry: (retryCount, error) => null,
  name: 'summaryProvider', // ログ（LogProviderObserver）に出す名前
);
