import '../models/app_user.dart';

/// 認証（ログイン・登録・ログアウト）の「約束」。
///
/// 画面や状態の層は、この約束だけを知っている。中身が偽物（メモリ上）か
/// 本物（Firebase Authentication）かは知らない。
/// 偽物は `fake/fake_auth_repository.dart`、本物は C-03 で作る。
///
/// 対応する要件: FR-AUTH-01〜05
abstract interface class AuthRepository {
  /// ログイン中のユーザー。ログアウト中は `null`。
  AppUser? get currentUser;

  /// ログイン状態の変化を流す。
  ///
  /// 聞き始めてしばらくすると、最初の状態（ログイン中のユーザー、または `null`）が
  /// 届く。そのあと、ログイン・ログアウトのたびに届く。
  /// 最初の状態が届くまでの間が、起動画面（S-01）を出している時間になる。
  Stream<AppUser?> authStateChanges();

  /// メールアドレスとパスワードでログインする。失敗したら [AuthFailure]。
  Future<void> signIn(String email, String password);

  /// 新規登録して、そのままログインする。失敗したら [AuthFailure]。
  Future<void> signUp(String email, String password);

  Future<void> signOut();
}

/// 認証の失敗。[message] は、そのまま画面に出せる日本語の文言（詳細設計 6章）。
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  static const invalidEmail = AuthFailure('メールアドレスの形式が正しくありません');
  static const wrongCredentials = AuthFailure('メールアドレスまたはパスワードが違います');
  static const emailAlreadyInUse = AuthFailure('このメールアドレスは登録済みです');
  static const weakPassword = AuthFailure('パスワードは6文字以上にしてください');
  static const network = AuthFailure('通信できませんでした。通信環境を確認してください');
  static const tooManyRequests = AuthFailure('試行回数が多すぎます。しばらくしてからお試しください');
  static const unknown = AuthFailure('エラーが発生しました。もう一度お試しください');

  @override
  String toString() => 'AuthFailure($message)';
}
