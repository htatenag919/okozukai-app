import 'dart:async';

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
        await _startupDone;
        if (!controller.hasListener) {
          return;
        }
        controller.add(_currentUser);
        subscription = _changes.stream.listen(controller.add);
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<void> signIn(String email, String password) async {
    await Future<void>.delayed(delay);
    final normalized = _normalize(email);
    if (!_isValidEmail(normalized)) {
      throw AuthFailure.invalidEmail;
    }
    final account = _accounts[normalized];
    // 「メールアドレスが違う」と「パスワードが違う」は、同じメッセージにする
    // （登録されているかを、外から推測されないため。詳細設計 6章）。
    if (account == null || account.password != password) {
      throw AuthFailure.wrongCredentials;
    }
    _setUser(AppUser(uid: account.uid, email: normalized));
  }

  @override
  Future<void> signUp(String email, String password) async {
    await Future<void>.delayed(delay);
    final normalized = _normalize(email);
    if (!_isValidEmail(normalized)) {
      throw AuthFailure.invalidEmail;
    }
    if (password.length < 6) {
      throw AuthFailure.weakPassword;
    }
    if (_accounts.containsKey(normalized)) {
      throw AuthFailure.emailAlreadyInUse;
    }
    final account = _Account(uid: 'fake-uid-${_nextUid++}', password: password);
    _accounts[normalized] = account;
    _setUser(AppUser(uid: account.uid, email: normalized));
  }

  @override
  Future<void> signOut() async {
    _setUser(null);
  }

  void _setUser(AppUser? user) {
    _currentUser = user;
    _changes.add(user);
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
