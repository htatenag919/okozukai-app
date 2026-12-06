import 'package:flutter/material.dart';

/// アプリ全体（MaterialApp）。
///
/// いまは土台だけ。ログイン状態で最初の画面を切り替える処理は、
/// A-07（feature/auth-flow）で作る。
class OkozukaiApp extends StatelessWidget {
  const OkozukaiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'おこづかい帳',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: Scaffold(
        appBar: AppBar(title: const Text('おこづかい帳')),
        body: const Center(child: Text('準備中')),
      ),
    );
  }
}
