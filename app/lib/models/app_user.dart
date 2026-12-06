/// ログイン中のユーザー。
///
/// 詳細設計では、Firebase の `User` 型を使う書き方（`Stream<User?>`）だったが、
/// Firebase のパッケージはまだ入れていないので、必要な2つだけを持つ自前の型にした。
/// 本物の AuthRepository（C-03）では、Firebase の `User` からこの型に変換する。
///
/// 対応する要件: FR-AUTH-05（ログイン状態の保持）
class AppUser {
  const AppUser({required this.uid, required this.email});

  /// ユーザーの ID。Firestore の `users/{uid}/expenses` の `{uid}` に使う。
  final String uid;

  final String email;

  @override
  bool operator ==(Object other) =>
      other is AppUser && other.uid == uid && other.email == email;

  @override
  int get hashCode => Object.hash(uid, email);

  @override
  String toString() => 'AppUser($uid, $email)';
}
