/// 認証（ログイン・新規登録）の入力チェック。
///
/// どのチェックも、問題があればエラー文言（[String]）を返し、
/// 問題がなければ `null` を返す。文言は詳細設計 4.2 の表のとおりに固定する。
///
/// 形式の細かい確認は、Firebase に任せる。ここでは「明らかな間違い」だけ止める。
///
/// 対応する要件: FR-AUTH-01、FR-AUTH-02、FR-AUTH-03
class AuthValidator {
  const AuthValidator();

  /// パスワードの最小文字数（新規登録のとき）。Firebase の既定に合わせる。
  static const int minPasswordLength = 6;

  /// 「何か @ 何か . 何か」の形かだけを確かめる、ゆるい形式。
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// メールアドレスをチェックする。前後の空白は無視する。
  String? validateEmail(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return 'メールアドレスを入力してください';
    }
    if (!_emailPattern.hasMatch(trimmed)) {
      return 'メールアドレスの形式が正しくありません';
    }
    return null;
  }

  /// パスワードをチェックする。
  ///
  /// [isSignUp] が `true`（新規登録）のときだけ、6文字以上かも確かめる。
  /// ログインでは、登録済みのパスワードを使うので、文字数は確かめない。
  /// パスワードの前後の空白は、そのままパスワードの一部として扱う（無視しない）。
  String? validatePassword(String value, {bool isSignUp = false}) {
    if (value.isEmpty) {
      return 'パスワードを入力してください';
    }
    if (isSignUp && value.length < minPasswordLength) {
      return 'パスワードは6文字以上にしてください';
    }
    return null;
  }
}
