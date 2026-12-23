import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/app.dart';
import 'package:okozukai_app/data/fake/fake_auth_repository.dart';
import 'package:okozukai_app/data/fake/fake_expense_repository.dart';
import 'package:okozukai_app/data/fake/fake_summary_api_client.dart';
import 'package:okozukai_app/state/repository_providers.dart';

/// 偽物の認証を差し込んで、アプリを起動する（`main.dart` と同じ使い方）。
Future<void> pumpApp(WidgetTester tester, FakeAuthRepository auth) {
  final expenses = FakeExpenseRepository();
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        expenseRepositoryProvider.overrideWithValue(expenses),
        summaryApiClientProvider.overrideWithValue(
          FakeSummaryApiClient(auth: auth, expenses: expenses),
        ),
      ],
      child: const OkozukaiApp(),
    ),
  );
}

const loginButtonKey = Key('loginButton'); // ログイン画面の「ログイン」ボタン
const listPageKey = Key('monthTotal'); // 一覧画面にある「月の合計」
const startup = Duration(milliseconds: 100);
const authDelay = Duration(milliseconds: 100);

void main() {
  group('ログイン状態で、最初の画面が切り替わる（FR-AUTH-05）', () {
    testWidgets('起動した直後は、起動画面（くるくる）が出る', (tester) async {
      final auth = FakeAuthRepository(startupDelay: startup);

      await pumpApp(tester, auth);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('おこづかい帳'), findsOneWidget);
      expect(find.byKey(loginButtonKey), findsNothing);

      // 後片付け: 偽物の待ち時間を進めて、最後まで終わらせる
      await tester.pump(startup);
    });

    testWidgets('ログアウト中なら、起動画面のあと、ログイン画面になる', (tester) async {
      final auth = FakeAuthRepository(startupDelay: startup);
      await pumpApp(tester, auth);

      await tester.pump(startup);
      await tester.pump();

      expect(find.byKey(loginButtonKey), findsOneWidget);
      expect(find.byKey(const Key('emailField')), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('ログイン済みなら、起動画面のあと、ログイン後の画面になる', (tester) async {
      final auth = FakeAuthRepository(startupDelay: startup);
      await tester.runAsync(
        () => auth.signIn(
          FakeAuthRepository.sampleEmail,
          FakeAuthRepository.samplePassword,
        ),
      );
      await pumpApp(tester, auth);

      await tester.pump(startup);
      await tester.pump();

      expect(find.byKey(listPageKey), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byKey(loginButtonKey), findsNothing);

      // 後片付け: 集計画面が頼んだ集計（偽物の待ち時間 0 秒のタイマー）を、最後まで終わらせる
      await tester.pump(const Duration(milliseconds: 1));
    });
  });

  group('ボタンで、ログイン状態が変わると、画面が自動で切り替わる', () {
    testWidgets('ログイン → ログアウト → ログイン画面に戻る（FR-AUTH-02、04）', (tester) async {
      final auth = FakeAuthRepository(startupDelay: startup, delay: authDelay);
      await pumpApp(tester, auth);
      await tester.pump(startup);
      await tester.pump();
      expect(find.byKey(loginButtonKey), findsOneWidget);

      // メールアドレスとパスワードを入力して、ログインのボタンを押す
      // → 通信中は、ボタンの中が、くるくるになる
      await tester.enterText(
        find.byKey(const Key('emailField')),
        FakeAuthRepository.sampleEmail,
      );
      await tester.enterText(
        find.byKey(const Key('passwordField')),
        FakeAuthRepository.samplePassword,
      );
      await tester.tap(find.byKey(loginButtonKey));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // 通信が終わる → ログイン状態が変わる → 自動でログイン後の画面になる
      await tester.pump(authDelay);
      await tester.pump();
      expect(find.byKey(listPageKey), findsOneWidget);
      expect(auth.currentUser?.email, FakeAuthRepository.sampleEmail);

      // 上のメニューを開いて「ログアウト」を選ぶ → 自動でログイン画面に戻る
      await tester.tap(find.byKey(const Key('menuButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ログアウト'));
      await tester.pumpAndSettle();
      expect(find.byKey(loginButtonKey), findsOneWidget);
      expect(auth.currentUser, isNull);
    });
  });
}
