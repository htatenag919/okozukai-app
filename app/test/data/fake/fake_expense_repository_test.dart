import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/data/expense_repository.dart';
import 'package:okozukai_app/data/fake/fake_expense_repository.dart';
import 'package:okozukai_app/models/category.dart';
import 'package:okozukai_app/models/expense.dart';
import 'package:okozukai_app/models/year_month.dart';

const december = YearMonth(2026, 12);

Expense sample({
  String? id,
  int amount = 100,
  Category category = Category.food,
  DateTime? date,
  String memo = '',
}) {
  return Expense(
    id: id,
    amount: amount,
    category: category,
    date: date ?? DateTime(2026, 12, 5),
    memo: memo,
  );
}

void main() {
  late FakeExpenseRepository repo;
  late List<List<Expense>> events;

  setUp(() {
    repo = FakeExpenseRepository();
    events = [];
  });

  /// 書き込みがサーバーに届くまで、少し時間がかかる偽物に入れ替える。
  /// （届くまでの時間が 0 だと、「未送信」の状態を挟む前に届いてしまう）
  void useSlowServer() {
    repo = FakeExpenseRepository(
      serverDelay: const Duration(milliseconds: 100),
    );
  }

  /// 12月の一覧を聞き始めて、最初の一覧が届くまで待つ。
  Future<void> watchDecember([String uid = 'u1']) async {
    repo.watchMonth(uid, december).listen(events.add);
    await pumpEventQueue();
  }

  group('書き込み: 追加（FR-EXP-01）', () {
    test('最初は、空の一覧が届く', () async {
      await watchDecember();

      expect(events, [<Expense>[]]);
    });

    test('追加すると、すぐ「未送信」で一覧に出て、あとで「送信済み」になる', () async {
      await watchDecember();

      final future = repo.add('u1', sample(amount: 850));
      await future;
      await pumpEventQueue();

      expect(events.length, 3);
      expect(events[0], isEmpty);
      // ① 端末の中に書き込んだ直後: 未送信。ID は、この時点で決まっている
      expect(events[1].single.isPending, true);
      expect(events[1].single.id, 'fake-0001');
      expect(events[1].single.amount, 850);
      // ② サーバーに届いた
      expect(events[2].single.isPending, false);
      expect(events[2].single.id, 'fake-0001');
    });

    test('追加した支出の ID は、呼んだ時点（Future を待つ前）で決まっている', () async {
      useSlowServer();
      await watchDecember();

      repo.add('u1', sample());
      await pumpEventQueue(times: 1);

      expect(events.last.single.id, 'fake-0001');
    });

    test('見ていない月の支出を追加しても、見ている月の一覧には出ない', () async {
      await watchDecember();

      await repo.add('u1', sample(date: DateTime(2026, 11, 30)));
      await pumpEventQueue();

      expect(events.last, isEmpty);
    });
  });

  group('通信がないとき（詳細設計 5.9、NFR-UX-02）', () {
    test('通信なしだと、いつまでも「未送信」のまま。エラーにはならない', () async {
      await watchDecember();
      repo.setOffline(true);

      var finished = false;
      repo.add('u1', sample()).then((_) => finished = true);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(finished, false);
      expect(events.last.single.isPending, true);
    });

    test('通信が戻ると、たまっていた書き込みが届く', () async {
      await watchDecember();
      repo.setOffline(true);
      final future = repo.add('u1', sample());
      await pumpEventQueue();

      repo.setOffline(false);
      await future;
      await pumpEventQueue();

      expect(events.last.single.isPending, false);
    });

    test('通信なしで2件書いて、戻ると、2件とも届く', () async {
      await watchDecember();
      repo.setOffline(true);
      final first = repo.add('u1', sample(amount: 1));
      final second = repo.add('u1', sample(amount: 2));

      repo.setOffline(false);
      await Future.wait([first, second]);
      await pumpEventQueue();

      expect(events.last.map((e) => e.isPending), [false, false]);
      expect(events.last.length, 2);
    });
  });

  group('サーバーに拒否されたとき（ルール違反など）', () {
    test('追加が拒否されると、一覧から消え、Future が ExpenseWriteFailure で失敗する', () async {
      await watchDecember();
      repo.rejectWrites = true;

      final future = repo.add('u1', sample());
      final failed = expectLater(future, throwsA(isA<ExpenseWriteFailure>()));
      await failed;
      await pumpEventQueue();

      expect(events[1].single.isPending, true); // いったん、端末の中に出る
      expect(events.last, isEmpty); // 拒否されて、取り消された
    });

    test('削除が拒否されると、消えた支出が、元に戻る', () async {
      useSlowServer();
      repo.seed('u1', [sample(id: 'a')]);
      await watchDecember();
      repo.rejectWrites = true;

      final future = repo.delete('u1', 'a');
      final failed = expectLater(future, throwsA(isA<ExpenseWriteFailure>()));
      await pumpEventQueue(times: 1);
      expect(events.last, isEmpty); // 端末の中では、いったん消える
      await failed;
      await pumpEventQueue();

      expect(events.last.single.id, 'a');
      expect(events.last.single.isPending, false);
    });
  });

  group('更新・削除（FR-EXP-03、04）', () {
    test('更新すると、値が変わる', () async {
      repo.seed('u1', [sample(id: 'a', amount: 100)]);
      await watchDecember();

      await repo.update('u1', sample(id: 'a', amount: 999, memo: '直した'));
      await pumpEventQueue();

      expect(events.last.single.amount, 999);
      expect(events.last.single.memo, '直した');
      expect(events.last.single.isPending, false);
    });

    test('更新の直後は、新しい値で「未送信」になる', () async {
      useSlowServer();
      repo.seed('u1', [sample(id: 'a', amount: 100)]);
      await watchDecember();

      final future = repo.update('u1', sample(id: 'a', amount: 999));
      await pumpEventQueue(times: 1);

      expect(events.last.single.amount, 999);
      expect(events.last.single.isPending, true);
      await future;
    });

    test('id がない支出は、更新できない', () {
      expect(() => repo.update('u1', sample()), throwsArgumentError);
    });

    test('削除すると、まだ届く前でも、すぐ一覧から消える', () async {
      useSlowServer();
      repo.seed('u1', [sample(id: 'a'), sample(id: 'b')]);
      await watchDecember();

      final future = repo.delete('u1', 'a');
      await pumpEventQueue(times: 1);

      expect(events.last.map((e) => e.id), ['b']);
      await future;
      await pumpEventQueue();
      expect(events.last.map((e) => e.id), ['b']);
    });
  });

  group('一覧の絞り込みと並び順（FR-LIST-01）', () {
    test('選んだ月の支出だけが、日付の新しい順に並ぶ', () async {
      repo.seed('u1', [
        sample(id: 'a', date: DateTime(2026, 12, 1)),
        sample(id: 'b', date: DateTime(2026, 12, 20)),
        sample(id: 'c', date: DateTime(2026, 12, 10)),
        sample(id: 'old', date: DateTime(2026, 11, 30)),
        sample(id: 'next', date: DateTime(2027, 1, 1)),
      ]);

      await watchDecember();

      expect(events.single.map((e) => e.id), ['b', 'c', 'a']);
    });

    test('同じ日付のときは、あとから作った支出が先に並ぶ', () async {
      await watchDecember();

      await repo.add('u1', sample(amount: 1));
      await repo.add('u1', sample(amount: 2));
      await pumpEventQueue();

      expect(events.last.map((e) => e.amount), [2, 1]);
    });

    test('他のユーザーの支出は、見えない', () async {
      repo.seed('u1', [sample(id: 'mine')]);
      repo.seed('u2', [sample(id: 'theirs')]);

      await watchDecember('u1');

      expect(events.single.map((e) => e.id), ['mine']);
    });

    test('他のユーザーが書き込んでも、自分の一覧は変わらない', () async {
      await watchDecember('u1');

      await repo.add('u2', sample());
      await pumpEventQueue();

      expect(events.last, isEmpty);
    });
  });

  group('seed と confirmedExpenses', () {
    test('seed は、id がない支出に ID をつけ、送信済みとして入れる', () async {
      repo.seed('u1', [sample(), sample(id: 'given')]);

      await watchDecember();

      expect(
        events.single.map((e) => e.id),
        containsAll(['given', 'fake-0001']),
      );
      expect(events.single.every((e) => !e.isPending), true);
    });

    test('confirmedExpenses は、未送信の支出を含まない', () async {
      repo.setOffline(true);
      repo.add('u1', sample());
      await pumpEventQueue();

      expect(repo.confirmedExpenses('u1', december), isEmpty);

      repo.setOffline(false);
      await pumpEventQueue();

      expect(repo.confirmedExpenses('u1', december).length, 1);
    });
  });
}
