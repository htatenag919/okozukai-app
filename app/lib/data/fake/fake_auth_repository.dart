import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;

import '../../models/app_user.dart';
import '../auth_repository.dart';

/// 認証の偽物（メモリ上で動く）。アプリを閉じると、登録した内容は消える。
///
/// 決まり:
/// - 最初から、サンプルのアカウント（[sampleEmail] / [samplePassword]）が登録済み
/// - 登録: 形式が正しいメールアドレスで、パスワードが6文字以上、まだ登録されていないこと
/// - ログイン: 登録済みのメールアドレスと、合っているパスワード
/// - メールアドレスは、大文字・小文字を区別しない（Firebase と同じ）
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.startupDelay = Duration.zero,
    this.delay = Duration.zero,
  }) {
    _accounts[sampleEmail] = const _Account(
      uid: sampleUid,
      password: samplePassword,
    );
    // 起動直後は、ログイン状態がまだ分からない。startupDelay が過ぎるまで、
    // authStateChanges は最初の状態を流さない（起動画面を出している時間）。
    _startupDone = Future<void>.delayed(startupDelay);
  }

  /// サンプルのアカウント。毎回の登録なしに、ログインして画面を確かめるため。
  static const String sampleEmail = 'test@example.com';
  static const String samplePassword = 'password123';

  /// サンプルのアカウントのユーザー ID。サンプルの支出は、この ID に入れる。
  static const String sampleUid = 'sample-user';

  /// 起動してから、最初のログイン状態が分かるまでの時間。
  final Duration startupDelay;

  /// ログイン・登録の通信にかかる時間（のつもり）。
  final Duration delay;

  final Map<String, _Account> _accounts = {};
  final StreamController<AppUser?> _changes = StreamController.broadcast(
    sync: true,
  );
  late final Future<void> _startupDone;
  AppUser? _currentUser;
  int _nextUid = 1;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Stream<AppUser?> authStateChanges() {
    late final StreamController<AppUser?> controller;
    StreamSubscription<AppUser?>? subscription;
    controller = StreamController<AppUser?>(
      onListen: () async {
        debugPrint(
          '[認証] ログイン状態の受け取りが始まった'
          '（最初の状態は ${startupDelay.inMilliseconds}ms 後に流す）',
        );
        await _startupDone;
        if (!controller.hasListener) {
          debugPrint('[認証] 待っている間に、受け取る人がいなくなった。何も流さない');
          return;
        }
        debugPrint('[認証] 最初のログイン状態を流す: $_currentUser');
        controller.add(_currentUser);
        subscription = _changes.stream.listen(controller.add);
      },
      onCancel: () {
        debugPrint('[認証] ログイン状態の受け取りが終わった');
        return subscription?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> signIn(String email, String password) async {
    debugPrint('[認証] signIn を頼まれた: $email');
    await Future<void>.delayed(delay);
    final normalized = _normalize(email);
    if (!_isValidEmail(normalized)) {
      throw _reject(AuthFailure.invalidEmail);
    }
    final account = _accounts[normalized];
    // 「メールアドレスが違う」と「パスワードが違う」は、同じメッセージにする
    // （登録されているかを、外から推測されないため。詳細設計 6章）。
    if (account == null || account.password != password) {
      throw _reject(AuthFailure.wrongCredentials);
    }
    _setUser(AppUser(uid: account.uid, email: normalized));
  }

  @override
  Future<void> signUp(String email, String password) async {
    debugPrint('[認証] signUp を頼まれた: $email');
    await Future<void>.delayed(delay);
    final normalized = _normalize(email);
    if (!_isValidEmail(normalized)) {
      throw _reject(AuthFailure.invalidEmail);
    }
    if (password.length < 6) {
      throw _reject(AuthFailure.weakPassword);
    }
    if (_accounts.containsKey(normalized)) {
      throw _reject(AuthFailure.emailAlreadyInUse);
    }
    final account = _Account(uid: 'fake-uid-${_nextUid++}', password: password);
    _accounts[normalized] = account;
    _setUser(AppUser(uid: account.uid, email: normalized));
  }

  @override
  Future<void> signOut() async {
    debugPrint('[認証] signOut を頼まれた');
    _setUser(null);
  }

  /// ログイン状態を変えて、受け取っている人に流す。
  void _setUser(AppUser? user) {
    debugPrint('[認証] ログイン状態を流す: $user');
    _currentUser = user;
    _changes.add(user);
  }

  /// 失敗をログに出してから、そのまま返す（`throw _reject(...)` の形で使う）。
  AuthFailure _reject(AuthFailure failure) {
    debugPrint('[認証] 失敗: ${failure.message}');
    return failure;
  }

  static String _normalize(String email) => email.trim().toLowerCase();

  static bool _isValidEmail(String email) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
}

class _Account {
  const _Account({required this.uid, required this.password});

  final String uid;
  final String password;
}
