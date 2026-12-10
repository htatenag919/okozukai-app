import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../state/auth_providers.dart';
import '../validation/auth_validator.dart';

/// S-02 ログイン画面。
///
/// メールアドレスとパスワードを入力して、「ログイン」を押す。
/// - 入力が正しくなければ、欄の下に、赤字でエラーを出す（入力チェック: [AuthValidator]）
/// - ログインに失敗したら、画面の上に、理由を出す（[AuthFailure] の文言）
/// - 通信中は、ボタンと入力欄を使えなくして、くるくるを出す
/// - ログインに成功したら、ここには何も書かなくても、`app.dart` が、
///   ログイン状態の変化を見て、画面を切り替える
///
/// 「新規登録はこちら」のリンクは、新規登録画面（A-10）を作るときに足す。
///
/// 対応する要件: FR-AUTH-02、FR-AUTH-03、NFR-UX-01
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  // 入力欄と、入力チェックをまとめて動かすための印。
  final _formKey = GlobalKey<FormState>();

  // 入力欄に、いま入力されている文字を取り出す道具。
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  static const _validator = AuthValidator();

  @override
  void dispose() {
    // 道具は、画面が消えるときに、片付ける。
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// 「ログイン」ボタン（またはキーボードの完了）を押したとき。
  void _submit() {
    debugPrint('[画面] 「ログイン」ボタンが押された');

    // 入力チェック。エラーがあれば、欄の下に赤字が出て、false が返る。
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      debugPrint('[画面] 入力チェックでエラーがあるので、ログインは頼まない');
      return;
    }

    // ref.read: ボタンを押したときに、1回だけ読んで、処理を頼む。
    ref
        .read(authControllerProvider.notifier)
        .signIn(_emailController.text.trim(), _passwordController.text);
  }

  @override
  Widget build(BuildContext context) {
    // ref.watch: 見ているデータが変わると、この build() がもう一度呼ばれる。
    final controllerState = ref.watch(authControllerProvider);
    final isLoading = controllerState.isLoading;
    final failure = controllerState.error;
    // 失敗の理由。AuthFailure なら、画面に出せる文言を持っている。
    // 実行中（isLoading）は、出さない。Riverpod は、実行中の状態にも、前回の失敗を
    // 残しているので、押し直したときに、古い失敗が出たままにならないようにする。
    final errorMessage = (failure == null || isLoading)
        ? null
        : (failure is AuthFailure
              ? failure.message
              : AuthFailure.unknown.message);
    debugPrint('[画面] LoginPage の build（ログイン実行中: $isLoading）');

    return Scaffold(
      appBar: AppBar(title: const Text('ログイン')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          errorMessage,
                          key: const Key('loginError'),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    TextFormField(
                      key: const Key('emailField'),
                      controller: _emailController,
                      enabled: !isLoading,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'メールアドレス',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          _validator.validateEmail(value ?? ''),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('passwordField'),
                      controller: _passwordController,
                      enabled: !isLoading,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      decoration: const InputDecoration(
                        labelText: 'パスワード',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          _validator.validatePassword(value ?? ''),
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      key: const Key('loginButton'),
                      // null を渡すと、ボタンが押せなくなる（通信中の二重押しを防ぐ）。
                      onPressed: isLoading ? null : _submit,
                      child: isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('ログイン'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
