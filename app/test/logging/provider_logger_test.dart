import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okozukai_app/logging/provider_logger.dart';

/// テストの中だけ、`debugPrint`（ログ）を集める。終わったら、元に戻す。
List<String> captureLogs() {
  final logs = <String>[];
  final original = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) {
    if (message != null) {
      logs.add(message);
    }
  };
  addTearDown(() => debugPrint = original);
  return logs;
}

class Counter extends Notifier<int> {
  @override
  int build() => 0;

  void increment() => state++;
}

final counterProvider = NotifierProvider<Counter, int>(
  Counter.new,
  name: 'counterProvider',
);

ProviderContainer containerWithLogger() {
  final container = ProviderContainer(observers: [const LogProviderObserver()]);
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('LogProviderObserver', () {
    test('棚が作られたときと、値が変わったときに、ログが出る', () {
      final logs = captureLogs();
      final container = containerWithLogger();

      container.read(counterProvider);
      container.read(counterProvider.notifier).increment();

      expect(logs, [
        '[Riverpod] 作られた: counterProvider = 0',
        '[Riverpod] 変わった: counterProvider: 0 → 1',
      ]);
    });

    test('名前（name:）を付けていない棚は、型の名前で出る', () {
      final logs = captureLogs();
      final container = containerWithLogger();
      final unnamed = Provider<int>((ref) => 42);

      container.read(unnamed);

      expect(logs.single, contains('Provider<int>'));
      expect(logs.single, contains('= 42'));
    });

    test('棚が捨てられたときに、ログが出る', () {
      final logs = captureLogs();
      final container = ProviderContainer(
        observers: [const LogProviderObserver()],
      );
      container.read(counterProvider);

      container.dispose();

      expect(logs, contains('[Riverpod] 捨てられた: counterProvider'));
    });

    test('棚がエラーになったときに、ログが出る', () {
      final logs = captureLogs();
      final container = containerWithLogger();
      final broken = Provider<int>(
        (ref) => throw StateError('こわれた'),
        name: 'brokenProvider',
      );

      expect(() => container.read(broken), throwsA(anything));

      expect(
        logs.any((line) => line.startsWith('[Riverpod] エラー: brokenProvider')),
        true,
        reason: logs.join('\n'),
      );
    });
  });
}
