import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/fake/fake_auth_repository.dart';
import 'data/fake/fake_expense_repository.dart';
import 'data/fake/fake_summary_api_client.dart';
import 'data/fake/sample_data.dart';
import 'logging/provider_logger.dart';
import 'state/repository_providers.dart';

void main() {
  // いまは、本物の Firebase・API の代わりに、メモリ上の偽物を使う（A-03）。
  // 本物に入れ替えるのは、C・D の工程。画面のコードは変えずに、ここだけ変える。
  final auth = FakeAuthRepository(
    startupDelay: const Duration(milliseconds: 800), // 起動画面を出している時間
    delay: const Duration(milliseconds: 500),
  );
  final expenses = FakeExpenseRepository(
    serverDelay: const Duration(seconds: 2), // 「未送信」の印が見える長さ
  )..seed(FakeAuthRepository.sampleUid, buildSampleExpenses(DateTime.now()));
  final summary = FakeSummaryApiClient(
    auth: auth,
    expenses: expenses,
    delay: const Duration(milliseconds: 500),
  );

  debugPrint(
    '[起動] 偽物のデータ取得を使う'
    '（サンプルのアカウント: ${FakeAuthRepository.sampleEmail} / ${FakeAuthRepository.samplePassword}）',
  );

  runApp(
    ProviderScope(
      // デバッグ実行のときだけ、棚（Provider）の変化をログに出す。
      observers: [if (kDebugMode) const LogProviderObserver()],
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        expenseRepositoryProvider.overrideWithValue(expenses),
        summaryApiClientProvider.overrideWithValue(summary),
      ],
      child: const OkozukaiApp(),
    ),
  );
}
