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
import 'package:okozukai_app/state/summary_providers.dart';

/// 選んだ月を、2026年12月に固定する（今月だと、テストの結果が日によって変わるため）。
class _December2026 extends SelectedMonthNotifier {
  @override
  YearMonth build() => const YearMonth(2026, 12);
}

/// 集計 API の偽物。呼ばれた月を記録し、月ごとに決めた合計（食費だけ）を返す。
class _RecordingSummaryClient implements SummaryApiClient {
  _RecordingSummaryClient(this.totals);

  /// 月 → 食費の合計。ない月は 0。
  final Map<YearMonth, int> totals;

  /// これが入っていると、失敗する。
  ApiFailure? failure;

  final List<YearMonth> requestedMonths = [];

  @override
  Future<Summary> fetchSummary(YearMonth month) async {
    requestedMonths.add(month);
    final failure = this.failure;
    if (failure != null) {
      throw failure;
    }
    final food = totals[month] ?? 0;
    return Summary(
      month: month.toString(),
      total: food,
      byCategory: [
        for (final category in Category.values)
          CategoryTotal(
            category: category,
            amount: category == Category.food ? food : 0,
          ),
      ],
    );
  }
}

const _user = AppUser(uid: 'u1', email: 'test@example.com');

void main() {
  late _RecordingSummaryClient client;

  ProviderContainer containerWith({AppUser? user = _user}) {
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(user)),
        summaryApiClientProvider.overrideWithValue(client),
        selectedMonthProvider.overrideWith(_December2026.new),
      ],
    );
    addTearDown(container.dispose);
    // 聞いている人がいないと、届いた値が残らない。画面の代わりに、聞いておく。
    container.listen(authStateProvider, (_, _) {});
    container.listen(summaryProvider, (_, _) {});
    return container;
  }

  setUp(() {
    client = _RecordingSummaryClient({
      const YearMonth(2026, 12): 3000,
      const YearMonth(2026, 11): 1200,
    });
  });

  group('summaryProvider（FR-SUM-02、FR-SUM-04）', () {
    test('選んだ月の集計を、集計 API から取る', () async {
      final container = containerWith();
      await pumpEventQueue();

      expect(container.read(summaryProvider).requireValue.total, 3000);
      expect(client.requestedMonths, [const YearMonth(2026, 12)]);
    });

    test('月を切り替えると、その月の集計を取り直す', () async {
      final container = containerWith();
      await pumpEventQueue();

      container.read(selectedMonthProvider.notifier).previous();
      await pumpEventQueue();

      expect(container.read(summaryProvider).requireValue.total, 1200);
      expect(client.requestedMonths.last, const YearMonth(2026, 11));
    });

    test('取り直し（invalidate）を頼むと、同じ月をもう一度取る', () async {
      final container = containerWith();
      await pumpEventQueue();
      client.totals[const YearMonth(2026, 12)] = 4500; // サーバー側で増えた

      container.invalidate(summaryProvider);
      await pumpEventQueue();

      expect(container.read(summaryProvider).requireValue.total, 4500);
      expect(client.requestedMonths, [
        const YearMonth(2026, 12),
        const YearMonth(2026, 12),
      ]);
    });

    test('失敗したら、自動で取り直さず、すぐエラーになる（中身は ApiFailure）', () async {
      client.failure = ApiFailure.unauthorized;
      final container = containerWith();
      await pumpEventQueue();
      // Riverpod の自動の取り直しは、最初 200ms 後。それより長く待っても、呼ばれない。
      await Future<void>.delayed(const Duration(milliseconds: 400));

      final summary = container.read(summaryProvider);
      expect(summary.isLoading, isFalse);
      expect(summary.error, ApiFailure.unauthorized);
      expect(client.requestedMonths, hasLength(1));
    });
  });

  group('ログアウト中（詳細設計 5.8）', () {
    test('集計 API を呼ばず、合計 0 の集計になる', () async {
      final container = containerWith(user: null);
      await pumpEventQueue();

      expect(container.read(summaryProvider).requireValue.total, 0);
      expect(client.requestedMonths, isEmpty);
    });
  });
}
