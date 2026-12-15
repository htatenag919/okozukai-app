import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/validation/auth_validator.dart';

void main() {
  const validator = AuthValidator();

  group('validateEmail（FR-AUTH-01、02）', () {
    test('空のときは「メールアドレスを入力してください」', () {
      expect(validator.validateEmail(''), 'メールアドレスを入力してください');
      expect(validator.validateEmail('   '), 'メールアドレスを入力してください');
    });

    test('形式が明らかに違うときは「メールアドレスの形式が正しくありません」', () {
      const bad = [
        'abc', // @ がない
        'a@b', // . がない
        '@example.com', // @ の前が空
        'a@.com', // @ の直後が .
        'a b@example.com', // 空白が入っている
        'a@@example.com', // @ が2つ
      ];
      for (final email in bad) {
        expect(
          validator.validateEmail(email),
          'メールアドレスの形式が正しくありません',
          reason: '"$email"',
        );
      }
    });

    test('正しい形式なら OK', () {
      expect(validator.validateEmail('test@example.com'), isNull);
      expect(validator.validateEmail('a@b.c'), isNull);
      expect(
        validator.validateEmail('first.last+tag@sub.example.co.jp'),
        isNull,
      );
    });

    test('前後の空白は無視する', () {
      expect(validator.validateEmail('  test@example.com  '), isNull);
    });
  });

  group('validatePassword（FR-AUTH-01、02）', () {
    test('空のときは「パスワードを入力してください」', () {
      expect(validator.validatePassword(''), 'パスワードを入力してください');
      expect(validator.validatePassword('', isSignUp: true), 'パスワードを入力してください');
    });

    test('ログインでは、文字数は確かめない（1文字でも OK）', () {
      expect(validator.validatePassword('a'), isNull);
      expect(validator.validatePassword('12345'), isNull);
    });

    test('新規登録では、6文字未満なら「パスワードは6文字以上にしてください」', () {
      expect(
        validator.validatePassword('12345', isSignUp: true),
        'パスワードは6文字以上にしてください',
      );
    });

    test('境界値: 新規登録で、ちょうど6文字なら OK', () {
      expect(validator.validatePassword('123456', isSignUp: true), isNull);
    });

    test('パスワードの前後の空白は、無視しない（パスワードの一部）', () {
      // 空白だけの1文字でも、「空」ではない
      expect(validator.validatePassword(' '), isNull);
      // 新規登録: 空白を含めて6文字なら OK
      expect(validator.validatePassword('abcd  ', isSignUp: true), isNull);
    });
  });
}
