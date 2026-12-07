import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/auth_providers.dart';

/// 【仮】ログイン後の画面。
///
/// ログインできたことを確かめるための、仮の画面。ログイン中のメールアドレスと、
/// ログアウトのボタンだけがある。A-06（feature/home-shell）で、下のタブ
/// （一覧 / 集計）つきの本物に作り直す。
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final email = ref.watch(authStateProvider).value?.email ?? '';
    final isLoading = ref.watch(authControllerProvider).isLoading;
    debugPrint('[画面] HomeShell の build（ログイン中: $email）');

    return Scaffold(
      appBar: AppBar(title: const Text('おこづかい帳')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('仮の一覧画面'),
            const SizedBox(height: 8),
            Text('ログイン中: $email'),
            const SizedBox(height: 24),
            if (isLoading)
              const CircularProgressIndicator()
            else
              OutlinedButton(
                onPressed: () {
                  debugPrint('[画面] 「ログアウト」ボタンが押された');
                  ref.read(authControllerProvider.notifier).signOut();
                },
                child: const Text('ログアウト'),
              ),
          ],
        ),
      ),
    );
  }
}
