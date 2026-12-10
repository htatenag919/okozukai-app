import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/data/auth_repository.dart';
import 'package:okozukai_app/data/fake/fake_auth_repository.dart';
import 'package:okozukai_app/models/app_user.dart';
import 'package:okozukai_app/state/auth_providers.dart';
import 'package:okozukai_app/state/repository_providers.dart';

void main() {
  late FakeAuthRepository auth;
  late ProviderContainer container;

  setUp(() {
    auth = FakeAuthRepository();
    container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
    );
    addTearDown(container.dispose);
  });

  AuthController controller() =>
      container.read(authControllerProvider.notifier);

  group('authStateProvider（FR-AUTH-05）', () {
    test('最初は読み込み中。ログイン状態が分かると、データ（ログアウト中は null）になる', () async {
      // 聞き始める（見る人がいないと、流れてこない）
      final subscription = container.listen(authStateProvider, (_, _) {});
      addTearDown(subscription.close);

      expect(container.read(authStateProvider).isLoading, true);

      await pumpEventQueue();

      expect(container.read(authStateProvider).hasValue, true);
      expect(container.read(authStateProvider).value, isNull);
    });

    test('ログイン・ログアウトに合わせて、値が変わる', () async {
      final subscription = container.listen(authStateProvider, (_, _) {});
      addTearDown(subscription.close);
      await pumpEventQueue();

      await controller().signIn(
        FakeAuthRepository.sampleEmail,
        FakeAuthRepository.samplePassword,
      );
      await pumpEventQueue();
      expect(
        container.read(authStateProvider).value,
        const AppUser(
          uid: FakeAuthRepository.sampleUid,
          email: FakeAuthRepository.sampleEmail,
        ),
      );

      await controller().signOut();
      await pumpEventQueue();
      expect(container.read(authStateProvider).value, isNull);
    });
  });

  group('AuthController（FR-AUTH-01〜04）', () {
    test('最初は、何も頼んでいない状態', () {
      final state = container.read(authControllerProvider);

      expect(state.isLoading, false);
      expect(state.hasError, false);
    });

    test('signIn が成功すると、エラーなしで終わる', () async {
      await controller().signIn(
        FakeAuthRepository.sampleEmail,
        FakeAuthRepository.samplePassword,
      );

      final state = container.read(authControllerProvider);
      expect(state.hasError, false);
      expect(auth.currentUser, isNotNull);
    });

    test('signIn が失敗すると、AuthFailure が入ったエラーになる（例外は投げ直さない）', () async {
      await controller().signIn(FakeAuthRepository.sampleEmail, 'wrong');

      final state = container.read(authControllerProvider);
      expect(state.hasError, true);
      expect(state.error, isA<AuthFailure>());
      expect((state.error! as AuthFailure).message, 'メールアドレスまたはパスワードが違います');
      expect(auth.currentUser, isNull);
    });

    test('失敗したあと、もう一度成功すると、エラーが消える', () async {
      await controller().signIn(FakeAuthRepository.sampleEmail, 'wrong');
      expect(container.read(authControllerProvider).hasError, true);

      await controller().signIn(
        FakeAuthRepository.sampleEmail,
        FakeAuthRepository.samplePassword,
      );

      expect(container.read(authControllerProvider).hasError, false);
    });

    test('signUp が成功すると、ログイン状態になる', () async {
      await controller().signUp('new@example.com', 'secret1');

      expect(container.read(authControllerProvider).hasError, false);
      expect(auth.currentUser?.email, 'new@example.com');
    });

    test('signUp が失敗すると（パスワードが短い）、AuthFailure が入る', () async {
      await controller().signUp('new@example.com', '123');

      final state = container.read(authControllerProvider);
      expect(state.error, isA<AuthFailure>());
      expect((state.error! as AuthFailure).message, 'パスワードは6文字以上にしてください');
    });

    test('signOut で、ログアウトする', () async {
      await controller().signIn(
        FakeAuthRepository.sampleEmail,
        FakeAuthRepository.samplePassword,
      );

      await controller().signOut();

      expect(auth.currentUser, isNull);
    });
  });
}
