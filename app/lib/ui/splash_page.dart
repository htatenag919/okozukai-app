import 'package:flutter/material.dart';

/// S-01 起動画面。
///
/// ログイン状態がまだ分からない間（起動してすぐ）だけ出る、一瞬の画面。
/// 対応する要件: FR-AUTH-05
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    debugPrint('[画面] SplashPage の build（起動画面）');
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('おこづかい帳', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
