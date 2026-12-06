import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/models/category.dart';

void main() {
  group('Category', () {
    test('5種類が、決まった順番で並ぶ', () {
      expect(Category.values, [
        Category.food,
        Category.daily,
        Category.transport,
        Category.hobby,
        Category.other,
      ]);
    });

    test('保存用の文字（key）と表示名（label）を持つ', () {
      expect(Category.food.key, 'food');
      expect(Category.food.label, '食費');
      expect(Category.daily.key, 'daily');
      expect(Category.daily.label, '日用品');
      expect(Category.transport.key, 'transport');
      expect(Category.transport.label, '交通');
      expect(Category.hobby.key, 'hobby');
      expect(Category.hobby.label, '趣味');
      expect(Category.other.key, 'other');
      expect(Category.other.label, 'その他');
    });

    test('fromKey: 5種類すべてを、文字から作れる', () {
      for (final category in Category.values) {
        expect(Category.fromKey(category.key), category);
      }
    });

    test('fromKey: 知らない文字のときは ArgumentError', () {
      expect(() => Category.fromKey('game'), throwsArgumentError);
      expect(() => Category.fromKey(''), throwsArgumentError);
      expect(() => Category.fromKey('FOOD'), throwsArgumentError);
    });
  });
}
