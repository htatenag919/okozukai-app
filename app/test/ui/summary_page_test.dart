import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/data/summary_api_client.dart';
import 'package:okozukai_app/models/app_user.dart';
import 'package:okozukai_app/models/category.dart';
import 'package:okozukai_app/models/summary.dart';
import 'package:okozukai_app/models/year_month.dart';
import 'package:okozukai_app/state/auth_providers.dart';
import 'package:okozukai_app/state/repository_providers.dart';
import 'package:okozukai_app/state/selected_month_provider.dart';
import 'package:okozukai_app/ui/summary_page.dart';

/// 選んだ月を、2026年12月に固定する（今月だと、テストの結果が日によって変わるため）。
class _December2026 extends SelectedMonthNotifier {
  @override
  YearMonth build() => const YearMonth(2026, 12);
}

/// 集計 API の偽物。月ごとに返す集計を決められる。
class _ControlledSummaryClient implements SummaryApiClient {
  /// 月 → 返す集計。ない月は、合計 0 の集計。
  final Map<YearMonth, Summary> summaries = {};

  /// この月の集計は、いつまでも届かない（通信が遅いときの再現）。
  YearMonth? neverArrives;

  /// これが入っていると、失敗する。
  ApiFailure? failure;

  @override
  Future<Summary> fetchSummary(YearMonth month) async {
    if (month == neverArrives) {
      return Completer<Summary>().future; // 終わらない Future
    }
    final failure = this.failure;
    if (failure != null) {
      throw failure;
    }
    return summaries[month] ?? _summary(month);
  }
}

Summary _summary(
  YearMonth month, {
  int food = 0,
  int daily = 0,
  int transport = 0,
  int hobby = 0,
  int other = 0,
}) {
  final amounts = {
    Category.food: food,
    Category.daily: daily,
    Category.transport: transport,
    Category.hobby: hobby,
    Category.other: other,
  };
  return Summary(
    month: month.toString(),
    total: amounts.values.reduce((a, b) => a + b),
    byCategory: [
      for (final category in Category.values)
        CategoryTotal(category: category, amount: amounts[category]!),
    ],
  );
}

const _user = AppUser(uid: 'u1', email: 'test@example.com');
const _december = YearMonth(2026, 12);
const _november = YearMonth(2026, 11);

/// 集計画面だけを表示する。12月は「食費 3,000円・交通 1,000円」、11月は「日用品 500円」。
Future<_ControlledSummaryClient> _pumpSummaryPage(
  WidgetTester tester, {
  void Function(_ControlledSummaryClient client)? setUp,
}) async {
  final client = _ControlledSummaryClient();
  client.summaries[_december] = _summary(
    _december,
    food: 3000,
    transport: 1000,
  );
  client.summaries[_november] = _summary(_november, daily: 500);
  setUp?.call(client);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(_user)),
        summaryApiClientProvider.overrideWithValue(client),
        selectedMonthProvider.overrideWith(_December2026.new),
      ],
      child: const MaterialApp(home: SummaryPage()),
    ),
  );
  await tester.pump(); // ログイン状態が届く
  await tester.pump(); // 集計が届く
  return client;
}

Future<void> tapAndPump(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump();
  await tester.pump();
}

Finder legendOf(Category category) => find.byKey(Key('legend_${category.key}'));

void main() {
  group('円グラフと凡例（FR-SUM-01、FR-SUM-04）', () {
    testWidgets('API の集計が、円グラフと、合計と、凡例（名前・金額・割合）で出る', (tester) async {
      await _pumpSummaryPage(tester);

      expect(find.byType(PieChart), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('summaryTotal'))).data,
        '合計 4,000円',
      );
      expect(
        find.descendant(of: legendOf(Category.food), matching: find.text('食費')),
        findsOneWidget,
      );
      expect(find.text('3,000円（75%）'), findsOneWidget);
      expect(find.text('1,000円（25%）'), findsOneWidget);
    });

    testWidgets('凡例には、1円以上のカテゴリだけが出る', (tester) async {
      await _pumpSummaryPage(tester);

      expect(legendOf(Category.food), findsOneWidget);
      expect(legendOf(Category.transport), findsOneWidget);
      expect(legendOf(Category.daily), findsNothing);
      expect(legendOf(Category.hobby), findsNothing);
      expect(legendOf(Category.other), findsNothing);
    });
  });

  group('データなし（FR-SUM-03）', () {
    testWidgets('総合計が 0 の月は、グラフの代わりに「データがありません」', (tester) async {
      await _pumpSummaryPage(tester);

      await tapAndPump(
        tester,
        find.byKey(const Key('nextMonthButton')),
      ); // 2027年1月

      expect(find.text('データがありません'), findsOneWidget);
      expect(find.byType(PieChart), findsNothing);
    });
  });

  group('月の切り替え（FR-SUM-02）', () {
    testWidgets('「前の月」を押すと、その月の集計に変わる', (tester) async {
      await _pumpSummaryPage(tester);

      await tapAndPump(tester, find.byKey(const Key('previousMonthButton')));

      expect(find.text('2026年11月'), findsOneWidget);
      expect(find.text('500円（100%）'), findsOneWidget);
      expect(legendOf(Category.food), findsNothing);
    });

    testWidgets('新しい月の集計が届くまでは、インジケーターを出し、前の月のグラフを出さない', (tester) async {
      await _pumpSummaryPage(
        tester,
        setUp: (client) => client.neverArrives = _november,
      );
      expect(find.byType(PieChart), findsOneWidget); // 12月

      await tapAndPump(tester, find.byKey(const Key('previousMonthButton')));

      expect(find.byKey(const Key('summaryLoading')), findsOneWidget);
      expect(find.byType(PieChart), findsNothing);
      expect(find.text('3,000円（75%）'), findsNothing);
    });
  });

  group('読み込み中・エラー（NFR-UX-01、NFR-UX-02）', () {
    testWidgets('集計が届くまでは、インジケーターを出す', (tester) async {
      await _pumpSummaryPage(
        tester,
        setUp: (client) => client.neverArrives = _december,
      );

      expect(find.byKey(const Key('summaryLoading')), findsOneWidget);
      expect(find.byType(PieChart), findsNothing);
    });

    testWidgets('401 のときは「ログインし直してください」と出し、アプリは落ちない', (tester) async {
      await _pumpSummaryPage(
        tester,
        setUp: (client) => client.failure = ApiFailure.unauthorized,
      );

      expect(find.text('ログインし直してください'), findsOneWidget);
      expect(find.byKey(const Key('summaryLoading')), findsNothing);
    });

    testWidgets('それ以外の失敗は「集計を取得できませんでした」', (tester) async {
      await _pumpSummaryPage(
        tester,
        setUp: (client) => client.failure = ApiFailure.failed,
      );

      expect(find.text('集計を取得できませんでした'), findsOneWidget);
    });
  });
}
