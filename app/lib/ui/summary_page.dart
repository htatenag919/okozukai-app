import 'package:flutter/material.dart';

/// 【仮】S-06 集計画面。
///
/// 今は、仮の文字だけ。月の切り替えと円グラフは、A-09（feature/summary-page）で作る。
///
/// 対応する要件: FR-SUM-01〜04（A-09 で対応する）
class SummaryPage extends StatelessWidget {
  const SummaryPage({super.key});

  @override
  Widget build(BuildContext context) {
    debugPrint('[画面] SummaryPage の build（仮の集計画面）');

    return Scaffold(
      appBar: AppBar(title: const Text('おこづかい帳')),
      body: const Center(child: Text('集計（仮の画面）')),
    );
  }
}
