import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/data/fake/fake_auth_repository.dart';
import 'package:okozukai_app/state/repository_providers.dart';
import 'package:okozukai_app/ui/login_page.dart';

const authDelay = Duration(milliseconds: 100);

/// ログイン画面だけを表示する（画面の切り替えは、app_test.dart で確かめる）。
Future<FakeAuthRepository> pumpLoginPage(WidgetTester tester) async {
  final auth = FakeAuthRepository(delay: authDelay);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
      child: const MaterialApp(home: LoginPage()),
    ),
  );
  // 偽物の認証は、作った直後に、待ち時間（0 秒）のタイマーを動かしている。
  // テストの終わりに、タイマーが残らないように、少し時間を進めておく。
  await tester.pump(const Duration(milliseconds: 1));
  return auth;
}

Future<void> enterCredentials(
  WidgetTester tester, {
  required String email,
  required String password,
}) async {
  await tester.enterText(find.byKey(const Key('emailField')), email);
  await tester.enterText(find.byKey(const Key('passwordField')), password);
}

Future<void> tapLogin(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('loginButton')));
  await tester.pump();
}

void main() {
  group('表示', () {
    testWidgets('メールアドレス欄、パスワード欄、「ログイン」ボタンが出る', (tester) async {
      await pumpLoginPage(tester);

      expect(find.byKey(const Key('emailField')), findsOneWidget);
      expect(find.byKey(const Key('passwordField')), findsOneWidget);
      expect(find.text('メールアドレス'), findsOneWidget);
      expect(find.text('パスワード'), findsOneWidget);
      expect(find.text('ログイン'), findsWidgets); // 上の帯とボタン
      expect(find.byKey(const Key('loginError')), findsNothing);
    });

    testWidgets('パスワードは、伏せ字になっている', (tester) async {
      await pumpLoginPage(tester);

      final field = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('passwordField')),
          matching: find.byType(EditableText),
        ),
      );
      expect(field.obscureText, true);
    });
  });

  group('入力チェック（FR-AUTH-02）', () {
    testWidgets('空のまま押すと、2つの欄の下に、エラーが出て、ログインは頼まない', (tester) async {
      final auth = await pumpLoginPage(tester);

      await tapLogin(tester);

      expect(find.text('メールアドレスを入力してください'), findsOneWidget);
      expect(find.text('パスワードを入力してください'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(auth.currentUser, isNull);
    });

    testWidgets('メールアドレスの形式が違うと、その欄の下にエラーが出る', (tester) async {
      await pumpLoginPage(tester);
      await enterCredentials(tester, email: 'abc', password: 'password123');

      await tapLogin(tester);

      expect(find.text('メールアドレスの形式が正しくありません'), findsOneWidget);
      expect(find.text('パスワードを入力してください'), findsNothing);
    });

    testWidgets('パスワードだけ空だと、パスワード欄の下にだけ、エラーが出る', (tester) async {
      await pumpLoginPage(tester);
      await enterCredentials(
        tester,
        email: FakeAuthRepository.sampleEmail,
        password: '',
      );

      await tapLogin(tester);

      expect(find.text('パスワードを入力してください'), findsOneWidget);
      expect(find.text('メールアドレスを入力してください'), findsNothing);
    });
  });

  group('ログイン（FR-AUTH-02、03、NFR-UX-01）', () {
    testWidgets('正しい入力で押すと、通信中は、くるくるが出てボタンが押せない', (tester) async {
      await pumpLoginPage(tester);
      await enterCredentials(
        tester,
        email: FakeAuthRepository.sampleEmail,
        password: FakeAuthRepository.samplePassword,
      );

      await tapLogin(tester);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.byKey(const Key('loginButton')),
      );
      expect(button.onPressed, isNull); // 押せない

      await tester.pump(authDelay); // 後片付け: 偽物の待ち時間を進める
      await tester.pump();
    });

    testWidgets('成功すると、偽物の認証が、ログイン状態になる', (tester) async {
      final auth = await pumpLoginPage(tester);
      await enterCredentials(
        tester,
        email: FakeAuthRepository.sampleEmail,
        password: FakeAuthRepository.samplePassword,
      );

      await tapLogin(tester);
      await tester.pump(authDelay);
      await tester.pump();

      expect(auth.currentUser?.email, FakeAuthRepository.sampleEmail);
      expect(find.byKey(const Key('loginError')), findsNothing);
    });

    testWidgets('メールアドレスの前後の空白は、無視してログインできる', (tester) async {
      final auth = await pumpLoginPage(tester);
      await enterCredentials(
        tester,
        email: '  ${FakeAuthRepository.sampleEmail}  ',
        password: FakeAuthRepository.samplePassword,
      );

      await tapLogin(tester);
      await tester.pump(authDelay);
      await tester.pump();

      expect(auth.currentUser, isNotNull);
    });

    testWidgets('パスワードが違うと、画面の上に失敗の理由が出て、ログイン画面のまま', (tester) async {
      final auth = await pumpLoginPage(tester);
      await enterCredentials(
        tester,
        email: FakeAuthRepository.sampleEmail,
        password: 'wrong-password',
      );

      await tapLogin(tester);
      await tester.pump(authDelay);
      await tester.pump();

      final errorText = tester.widget<Text>(
        find.byKey(const Key('loginError')),
      );
      expect(errorText.data, 'メールアドレスまたはパスワードが違います');
      expect(auth.currentUser, isNull);
      // くるくるは消えて、もう一度押せる
      expect(find.byType(CircularProgressIndicator), findsNothing);
      final button = tester.widget<FilledButton>(
        find.byKey(const Key('loginButton')),
      );
      expect(button.onPressed, isNotNull);
    });

    testWidgets('失敗したあと、直して押し直すと、ログインできて、エラーが消える', (tester) async {
      final auth = await pumpLoginPage(tester);
      await enterCredentials(
        tester,
        email: FakeAuthRepository.sampleEmail,
        password: 'wrong-password',
      );
      await tapLogin(tester);
      await tester.pump(authDelay);
      await tester.pump();
      expect(find.byKey(const Key('loginError')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('passwordField')),
        FakeAuthRepository.samplePassword,
      );
      await tapLogin(tester);
      expect(find.byKey(const Key('loginError')), findsNothing); // 実行中は、消える
      await tester.pump(authDelay);
      await tester.pump();

      expect(auth.currentUser, isNotNull);
    });
  });
}
