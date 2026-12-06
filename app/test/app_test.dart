import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/app.dart';

void main() {
  testWidgets('アプリが起動して、タイトルが表示される', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: OkozukaiApp()));

    expect(find.text('おこづかい帳'), findsOneWidget);
    expect(find.text('準備中'), findsOneWidget);
  });
}
