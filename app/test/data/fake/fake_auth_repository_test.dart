import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/data/auth_repository.dart';
import 'package:okozukai_app/data/fake/fake_auth_repository.dart';
import 'package:okozukai_app/models/app_user.dart';

/// 失敗するはずの処理が、指定の [AuthFailure] で失敗することを確かめる。
Matcher throwsAuthFailure(AuthFailure expected) => throwsA(
  isA<AuthFailure>().having(
    (failure) => failure.message,
    'message',
    expected.message,
  ),
);

void main() {
  late FakeAuthRepository auth;

  setUp(() {
    auth = FakeAuthRepository();
  });

  group('signUp（FR-AUTH-01）', () {
    test('登録すると、そのままログイン状態になる', () async {
      await auth.signUp('new@example.com', 'secret1');

      expect(auth.currentUser?.email, 'new@example.com');
      expect(auth.currentUser?.uid, isNotEmpty);
    });

    test('メールアドレスは、前後の空白と大文字・小文字を無視する', () async {
      await auth.signUp('  New@Example.COM ', 'secret1');

      expect(auth.currentUser?.email, 'new@example.com');
    });

    test('パスワードが6文字未満なら、weakPassword', () async {
      await expectLater(
        auth.signUp('new@example.com', '12345'),
        throwsAuthFailure(AuthFailure.weakPassword),
      );
      expect(auth.currentUser, isNull);
    });

    test('パスワードが、ちょうど6文字なら OK', () async {
      await auth.signUp('new@example.com', '123456');

      expect(auth.currentUser, isNotNull);
    });

    test('形式が違うメールアドレスなら、invalidEmail', () async {
      for (final email in [
        '',
        'abc',
        'a@b',
        '@example.com',
        'a b@example.com',
      ]) {
        await expectLater(
          auth.signUp(email, 'secret1'),
          throwsAuthFailure(AuthFailure.invalidEmail),
          reason: '"$email"',
        );
      }
    });

    test('登録済みのメールアドレスなら、emailAlreadyInUse', () async {
      await auth.signUp('new@example.com', 'secret1');
      await auth.signOut();

      await expectLater(
        auth.signUp('NEW@example.com', 'another1'),
        throwsAuthFailure(AuthFailure.emailAlreadyInUse),
      );
    });

    test('サンプルのアカウントと同じメールアドレスでも、登録済みとして断る', () async {
      await expectLater(
        auth.signUp(FakeAuthRepository.sampleEmail, 'secret1'),
        throwsAuthFailure(AuthFailure.emailAlreadyInUse),
      );
    });
  });

  group('signIn（FR-AUTH-02、03）', () {
    test('サンプルのアカウントで、ログインできる', () async {
      await auth.signIn(
        FakeAuthRepository.sampleEmail,
        FakeAuthRepository.samplePassword,
      );

      expect(
        auth.currentUser,
        const AppUser(
          uid: FakeAuthRepository.sampleUid,
          email: FakeAuthRepository.sampleEmail,
        ),
      );
    });

    test('登録したアカウントで、ログアウトしたあと、またログインできる', () async {
      await auth.signUp('new@example.com', 'secret1');
      final uid = auth.currentUser?.uid;
      await auth.signOut();

      await auth.signIn('new@example.com', 'secret1');

      expect(auth.currentUser?.uid, uid);
    });

    test('パスワードが違うと、wrongCredentials', () async {
      await expectLater(
        auth.signIn(FakeAuthRepository.sampleEmail, 'wrong-password'),
        throwsAuthFailure(AuthFailure.wrongCredentials),
      );
      expect(auth.currentUser, isNull);
    });

    test('登録されていないメールアドレスでも、同じ wrongCredentials', () async {
      await expectLater(
        auth.signIn('nobody@example.com', 'secret1'),
        throwsAuthFailure(AuthFailure.wrongCredentials),
      );
    });

    test('形式が違うメールアドレスなら、invalidEmail', () async {
      await expectLater(
        auth.signIn('abc', 'secret1'),
        throwsAuthFailure(AuthFailure.invalidEmail),
      );
    });
  });

  group('signOut（FR-AUTH-04）', () {
    test('ログアウトすると、ログイン状態でなくなる', () async {
      await auth.signIn(
        FakeAuthRepository.sampleEmail,
        FakeAuthRepository.samplePassword,
      );

      await auth.signOut();

      expect(auth.currentUser, isNull);
    });
  });

  group('authStateChanges（FR-AUTH-05）', () {
    test('最初の状態（ログアウト中 = null）と、そのあとの変化が、順に流れる', () async {
      final events = <AppUser?>[];
      final subscription = auth.authStateChanges().listen(events.add);
      await pumpEventQueue();
      expect(events, [null]);

      await auth.signIn(
        FakeAuthRepository.sampleEmail,
        FakeAuthRepository.samplePassword,
      );
      await pumpEventQueue();
      await auth.signOut();
      await pumpEventQueue();

      expect(events, [
        null,
        const AppUser(
          uid: FakeAuthRepository.sampleUid,
          email: FakeAuthRepository.sampleEmail,
        ),
        null,
      ]);
      await subscription.cancel();
    });

    test('ログイン済みのときに聞き始めると、最初にそのユーザーが届く', () async {
      await auth.signIn(
        FakeAuthRepository.sampleEmail,
        FakeAuthRepository.samplePassword,
      );

      final first = await auth.authStateChanges().first;

      expect(first?.email, FakeAuthRepository.sampleEmail);
    });

    test('startupDelay が過ぎるまで、最初の状態は届かない（起動画面の時間）', () async {
      final slow = FakeAuthRepository(
        startupDelay: const Duration(milliseconds: 100),
      );
      final events = <AppUser?>[];
      final subscription = slow.authStateChanges().listen(events.add);

      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(events, isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(events, [null]);
      await subscription.cancel();
    });
  });
}
