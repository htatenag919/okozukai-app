import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;

/// すべてのテストの前に、1回動く設定（Flutter の決まった名前のファイル）。
///
/// アプリの中の `debugPrint`（ログ）を、テストでは出さない。
/// 出すと、テストの結果の表示が、ログで埋まってしまうため。
/// ログの内容を確かめたいテストは、そのテストの中で、`debugPrint` を入れ替える。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  debugPrint = (String? message, {int? wrapWidth}) {};
  await testMain();
}
