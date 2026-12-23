import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/ui/formatters.dart';

void main() {
  group('formatYen（FR-LIST-01、FR-LIST-02、FR-SUM-01）', () {
    test('3桁ごとにカンマを入れて、「円」を付ける', () {
      expect(formatYen(0), '0円');
      expect(formatYen(300), '300円');
      expect(formatYen(12800), '12,800円');
      expect(formatYen(999999), '999,999円');
    });
  });
}
