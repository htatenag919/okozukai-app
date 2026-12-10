import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fake/fake_auth_repository.dart';
import '../state/auth_providers.dart';

/// 【仮】ログイン画面（S-02）。
///
/// ログイン状態で画面が切り替わるところを確かめるための、仮の画面。
/// メールアドレスやパスワードの入力欄はなく、サンプルのアカウントでログインする
/// ボタンだけがある。A-05（feature/login-page）で、本物のログイン画面に作り直す。
///
/// サンプルのアカウントは偽物の認証の定数を使っているので、この画面は、
/// 偽物を本物に入れ替える前（C-03）には作り直しておく。
class LoginPage extends ConsumerWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ref.watch: 見ているデータが変わると、この build() がもう一度呼ばれる。
    final isLoading = ref.watch(authControllerProvider).isLoading;
    debugPrint('[画面] LoginPage の build（ログイン実行中: $isLoading）');

    return Scaffold(
      appBar: AppBar(title: const Text('ログイン')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('仮のログイン画面'),
            const SizedBox(height: 24),
            if (isLoading)
              const CircularProgressIndicator()
            else
              FilledButton(
                // ref.read: ボタンを押したときに、1回だけ読んで、処理を頼む。
                onPressed: () {
                  debugPrint('[画面] 「ログイン」ボタンが押された');
                  ref
                      .read(authControllerProvider.notifier)
                      .signIn(
                        FakeAuthRepository.sampleEmail,
                        FakeAuthRepository.samplePassword,
                      );
                },
                child: const Text('サンプルのアカウントでログイン（仮）'),
              ),
          ],
        ),
      ),
    );
  }
}
