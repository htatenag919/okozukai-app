import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;

import '../../models/expense.dart';
import '../../models/year_month.dart';
import '../expense_repository.dart';

/// 支出の保存・読み取りの偽物（メモリ上で動く）。アプリを閉じると、消える。
///
/// 本物の Firestore の動き（詳細設計 5.9）を真似る。
/// - 書き込むと、**すぐ**一覧に出る。そのとき `isPending`（未送信）は `true`
/// - [serverDelay] が過ぎると、サーバーに届いたことになり、`isPending` が `false` になる
/// - [setOffline] で通信なしにすると、いつまでも未送信のまま。通信が戻ると届く
/// - [rejectWrites] を `true` にすると、サーバーに拒否される。端末の中の変更は
///   取り消され、書き込みの [Future] が [ExpenseWriteFailure] で失敗する
class FakeExpenseRepository implements ExpenseRepository {
  FakeExpenseRepository({this.serverDelay = Duration.zero});

  /// 書き込みがサーバーに届くまでの時間（のつもり）。
  final Duration serverDelay;

  /// `true` にすると、書き込みがサーバーに拒否される（ルール違反の再現）。
  bool rejectWrites = false;

  bool _offline = false;

  /// サーバーに届いた支出（ユーザー ID ごと、支出の ID ごと）。
  final Map<String, Map<String, Expense>> _confirmed = {};

  /// まだサーバーに届いていない書き込み（古い順）。
  final List<_PendingWrite> _pending = [];

  /// 変化があったことを知らせる（一覧を聞いている人に、最新を流すため）。
  final StreamController<void> _changes = StreamController.broadcast(
    sync: true,
  );

  int _nextId = 1;

  bool get isOffline => _offline;

  /// 通信なし / ありを切り替える。通信が戻ると、たまっていた書き込みが届く。
  void setOffline(bool offline) {
    debugPrint('[支出] 通信を切り替えた: ${offline ? '通信なし' : '通信あり'}');
    _offline = offline;
    if (!offline) {
      for (final write in List.of(_pending)) {
        _trySend(write);
      }
    }
  }

  /// サンプルの支出を、「サーバーに届いた状態」で入れる。
  /// [Expense.id] が `null` のものには、ID をつける。
  void seed(String uid, Iterable<Expense> expenses) {
    final store = _confirmed.putIfAbsent(uid, () => {});
    for (final expense in expenses) {
      final id = expense.id ?? _newId();
      store[id] = _copy(expense, id: id, isPending: false);
    }
    debugPrint('[支出] サンプルを入れた: uid=$uid ${expenses.length}件');
    _changes.add(null);
  }

  /// サーバーに届いた支出だけを返す（未送信は含まない）。
  /// 偽物の集計 API が、サーバー側の合計として使う。
  List<Expense> confirmedExpenses(String uid, YearMonth month) {
    final list = (_confirmed[uid]?.values ?? const <Expense>[])
        .where((expense) => YearMonth.fromDate(expense.date) == month)
        .toList();
    return List.unmodifiable(list);
  }

  @override
  Stream<List<Expense>> watchMonth(String uid, YearMonth month) {
    late final StreamController<List<Expense>> controller;
    StreamSubscription<void>? subscription;

    // 最新の一覧を作って、受け取っている人に流す。
    void emit(String reason) {
      final list = _snapshot(uid, month);
      debugPrint('[支出] 一覧を流す（$reason）: $month ${list.length}件');
      controller.add(list);
    }

    controller = StreamController<List<Expense>>(
      onListen: () {
        debugPrint('[支出] 一覧の受け取りが始まった: uid=$uid $month');
        emit('最初');
        subscription = _changes.stream.listen((_) => emit('変化があった'));
      },
      onCancel: () {
        debugPrint('[支出] 一覧の受け取りが終わった: uid=$uid $month');
        return subscription?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> add(String uid, Expense expense) {
    final id = _newId();
    debugPrint('[支出] add を頼まれた: id=$id 金額=${expense.amount}');
    return _write(_PendingWrite(uid: uid, id: id, expense: expense));
  }

  @override
  Future<void> update(String uid, Expense expense) {
    final id = expense.id;
    if (id == null) {
      throw ArgumentError.value(expense, 'expense', 'update には id が必要です');
    }
    debugPrint('[支出] update を頼まれた: id=$id 金額=${expense.amount}');
    return _write(_PendingWrite(uid: uid, id: id, expense: expense));
  }

  @override
  Future<void> delete(String uid, String id) {
    debugPrint('[支出] delete を頼まれた: id=$id');
    return _write(_PendingWrite(uid: uid, id: id));
  }

  // ---- ここから、内部の処理 ----

  Future<void> _write(_PendingWrite write) {
    _pending.add(write);
    _changes.add(null); // 端末の中の変更は、すぐ一覧に出る
    _trySend(write);
    return write.completer.future;
  }

  void _trySend(_PendingWrite write) {
    if (_offline || write.sending) {
      if (_offline) {
        debugPrint('[支出] 通信なしのため、送信を待つ: id=${write.id}');
      }
      return;
    }
    write.sending = true;
    Timer(serverDelay, () => _arrive(write));
  }

  /// 書き込みがサーバーに届いた（または、拒否された）。
  void _arrive(_PendingWrite write) {
    write.sending = false;
    if (!_pending.contains(write) || _offline) {
      return; // 通信が切れたので、届かなかった。通信が戻るまで、待つ。
    }
    _pending.remove(write);
    if (rejectWrites) {
      debugPrint('[支出] サーバーに拒否された: id=${write.id}（端末の中の変更を取り消す）');
      write.completer.completeError(
        const ExpenseWriteFailure('サーバーに書き込みを拒否されました'),
      );
    } else {
      final store = _confirmed.putIfAbsent(write.uid, () => {});
      final expense = write.expense;
      if (expense == null) {
        store.remove(write.id);
      } else {
        store[write.id] = _copy(expense, id: write.id, isPending: false);
      }
      debugPrint('[支出] サーバーに反映された: id=${write.id}');
      write.completer.complete();
    }
    _changes.add(null);
  }

  /// 画面に見せる一覧: 「サーバーに届いた支出」に、「未送信の書き込み」を重ねたもの。
  List<Expense> _snapshot(String uid, YearMonth month) {
    final view = Map<String, Expense>.of(_confirmed[uid] ?? const {});
    for (final write in _pending.where((write) => write.uid == uid)) {
      final expense = write.expense;
      if (expense == null) {
        view.remove(write.id);
      } else {
        view[write.id] = _copy(expense, id: write.id, isPending: true);
      }
    }
    final list = view.values
        .where((expense) => YearMonth.fromDate(expense.date) == month)
        .toList();
    // 日付の新しい順。同じ日付のときは、あとから作った順（ID が新しい順）。
    list.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : (b.id ?? '').compareTo(a.id ?? '');
    });
    return List.unmodifiable(list);
  }

  /// `fake-0001` のように、桁をそろえる（文字として比べたとき、作った順に並ぶ）。
  String _newId() => 'fake-${(_nextId++).toString().padLeft(4, '0')}';

  static Expense _copy(
    Expense source, {
    required String id,
    required bool isPending,
  }) {
    return Expense(
      id: id,
      amount: source.amount,
      category: source.category,
      date: source.date,
      memo: source.memo,
      isPending: isPending,
    );
  }
}

/// まだサーバーに届いていない書き込み1件。[expense] が `null` なら、削除。
class _PendingWrite {
  _PendingWrite({required this.uid, required this.id, this.expense});

  final String uid;
  final String id;
  final Expense? expense;
  final Completer<void> completer = Completer<void>();

  /// 送信の予約をしているか（二重に予約しないための印）。
  bool sending = false;
}
