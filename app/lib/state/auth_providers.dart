import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';
import 'repository_providers.dart';

/// ログイン状態（ログイン中のユーザー。ログアウト中は `null`）。
///
/// 画面が `ref.watch(authStateProvider)` で見ておくと、ログイン・ログアウトの
/// たびに `build()` がもう一度呼ばれて、画面が切り替わる。
///
/// [AsyncValue] の3つの状態:
/// - 読み込み中（`loading`）: 起動してから、最初のログイン状態が分かるまで
///   → 起動画面（S-01）を出す
/// - データあり（`data`）: ユーザーが `null` ならログアウト中、そうでなければログイン中
/// - エラー（`error`）: ログイン状態を調べられなかった
///
/// 対応する要件: FR-AUTH-05（再起動してもログイン状態が続く）
final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
}, name: 'authStateProvider'); // ログ（LogProviderObserver）に出す名前

/// ログイン・登録・ログアウトを頼む窓口。
///
/// 画面は、データ取得の層（[AuthRepository]）を直接呼ばず、ここを通す
/// （画面 → 状態 → データ取得。詳細設計 1.1）。
///
/// このクラスの [state] は、**いま頼んだ処理の結果**（実行中 / 成功 / 失敗）。
/// ログイン状態そのものは [authStateProvider] が持つ。
/// 失敗したとき、[state] は `AsyncError` になり、中身は `AuthFailure`
/// （画面に出せる日本語の文言つき）。
///
/// 対応する要件: FR-AUTH-01〜04
class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {
    // 最初は、何も頼んでいない状態。
  }

  Future<void> signIn(String email, String password) {
    return _run(
      'signIn',
      () => ref.read(authRepositoryProvider).signIn(email, password),
    );
  }

  Future<void> signUp(String email, String password) {
    return _run(
      'signUp',
      () => ref.read(authRepositoryProvider).signUp(email, password),
    );
  }

  Future<void> signOut() {
    return _run('signOut', () => ref.read(authRepositoryProvider).signOut());
  }

  /// 処理を実行して、実行中 → 成功 / 失敗 を [state] に入れる。
  /// [name] は、ログに出す処理の名前。
  Future<void> _run(String name, Future<void> Function() action) async {
    debugPrint('[AuthController] $name を頼まれた');
    state = const AsyncLoading();
    // guard は、例外が出ても投げ直さず、AsyncError に入れてくれる。
    state = await AsyncValue.guard(action);
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
  name: 'authControllerProvider',
);
