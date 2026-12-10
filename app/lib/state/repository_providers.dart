import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../data/expense_repository.dart';
import '../data/summary_api_client.dart';

// データ取得の「約束」を、画面や状態から使えるようにする置き場所（Provider）。
//
// どれも、ここでは中身を決めない。`main.dart` で、偽物（いまは A-03）か
// 本物（C・D の工程）を、`ProviderScope(overrides: [...])` で入れる。
// 画面や状態は、`ref.watch(authRepositoryProvider)` のように使うだけで、
// 偽物か本物かを知らなくてよい。

const _message = 'main.dart の ProviderScope(overrides: ...) で設定してください';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => throw UnimplementedError('authRepositoryProvider: $_message'),
  name: 'authRepositoryProvider', // ログ（LogProviderObserver）に出す名前
);

final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => throw UnimplementedError('expenseRepositoryProvider: $_message'),
  name: 'expenseRepositoryProvider',
);

final summaryApiClientProvider = Provider<SummaryApiClient>(
  (ref) => throw UnimplementedError('summaryApiClientProvider: $_message'),
  name: 'summaryApiClientProvider',
);
