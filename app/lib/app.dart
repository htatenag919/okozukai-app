import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'state/auth_providers.dart';
import 'ui/home_shell.dart';
import 'ui/login_page.dart';
import 'ui/splash_page.dart';

/// アプリ全体（MaterialApp）。
///
/// ログイン状態（[authStateProvider]）を見て、最初に出す画面を切り替える。
///
/// | ログイン状態 | 出す画面 |
/// |---|---|
/// | 読み込み中（最初の状態を待っている） | 起動画面（S-01） |
/// | ログアウト中 | ログイン画面（S-02） |
/// | ログイン中 | ログイン後の画面（一覧が最初のタブ） |
///
/// ログイン・ログアウトの成功後に、画面を直接切り替える処理はない。
/// ログイン状態が変わると、この `build()` がもう一度呼ばれて、自動で切り替わる。
///
/// 対応する要件: FR-AUTH-05、FR-AUTH-04
class OkozukaiApp extends ConsumerWidget {
  const OkozukaiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    debugPrint('[画面] OkozukaiApp の build: authState = $authState');

    return MaterialApp(
      title: 'おこづかい帳',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: authState.when(
        loading: () => const SplashPage(),
        // ログイン状態を調べられなかったとき。ErrorView（再読み込み）は A-13 で作る。
        error: (_, _) =>
            const Scaffold(body: Center(child: Text('ログイン状態を確認できませんでした'))),
        data: (user) => user == null ? const LoginPage() : const HomeShell(),
      ),
    );
  }
}
