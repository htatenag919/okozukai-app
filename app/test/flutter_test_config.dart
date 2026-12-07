import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;

/// すべてのテストの前に、1回動く設定（Flutter の決まった名前のファイル）。
///
/// アプリの中の `debugPrint`（ログ）を、ふつうのテスト（`test`）では出さない。
/// 出すと、テストの結果の表示が、ログで埋まってしまうため。
/// ログの内容を確かめたいテストは、そのテストの中で、`debugPrint` を入れ替える。
///
/// 注意: 画面のテスト（`testWidgets`）では、flutter_test が、テストごとに
/// `debugPrint` を元の関数に戻す（さらに、入れ替えたままだと、テストの終わりの検査で
/// エラーになる）。そのため、画面のテストでは、ログを無効にできず、出力に混ざる。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  debugPrint = (String? message, {int? wrapWidth}) {};
  await testMain();
}
