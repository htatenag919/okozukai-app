/// 支出のカテゴリ（5種類）。
///
/// 並び順は、画面の表示順と、集計 API の返す順に使う。
/// 対応する要件: FR-EXP-02（カテゴリは5種類から1つ）、FR-SUM-01
enum Category {
  food('food', '食費'),
  daily('daily', '日用品'),
  transport('transport', '交通'),
  hobby('hobby', '趣味'),
  other('other', 'その他');

  const Category(this.key, this.label);

  /// Firestore と集計 API で使う文字列。
  final String key;

  /// 画面に出す名前。
  final String label;

  /// 文字列から Category を作る。
  ///
  /// 知らない文字列のときは [ArgumentError] を投げる
  /// （保存されたデータが壊れているサイン）。
  static Category fromKey(String key) {
    return Category.values.firstWhere(
      (category) => category.key == key,
      orElse: () => throw ArgumentError.value(key, 'key', '知らないカテゴリです'),
    );
  }
}
