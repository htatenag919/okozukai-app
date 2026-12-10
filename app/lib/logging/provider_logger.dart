import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 棚（Provider）の値が変わるたびに、ログを出す。デバッグ用。
///
/// `ProviderScope(observers: [...])` に入れると、Riverpod が、棚の変化を
/// このクラスに知らせてくれる。コードに1行ずつログを書かなくても、
/// 「どの棚が、いつ、何に変わったか」が分かる。
///
/// 出力の例:
/// ```
/// [Riverpod] 作られた: authStateProvider = AsyncLoading<AppUser?>()
/// [Riverpod] 変わった: authStateProvider: AsyncLoading<AppUser?>() → AsyncData<AppUser?>(value: null)
/// ```
base class LogProviderObserver extends ProviderObserver {
  const LogProviderObserver();

  /// 棚が、初めて使われて、作られた。
  @override
  void didAddProvider(ProviderObserverContext context, Object? value) {
    debugPrint('[Riverpod] 作られた: ${_name(context)} = $value');
  }

  /// 棚の値が、変わった。
  @override
  void didUpdateProvider(
    ProviderObserverContext context,
    Object? previousValue,
    Object? newValue,
  ) {
    debugPrint(
      '[Riverpod] 変わった: ${_name(context)}: $previousValue → $newValue',
    );
  }

  /// 棚が、エラーになった。
  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    debugPrint('[Riverpod] エラー: ${_name(context)}: $error');
  }

  /// 棚が、使われなくなって、捨てられた。
  @override
  void didDisposeProvider(ProviderObserverContext context) {
    debugPrint('[Riverpod] 捨てられた: ${_name(context)}');
  }

  /// 棚の名前。`name:` を付けていない棚は、型の名前を使う。
  static String _name(ProviderObserverContext context) {
    return context.provider.name ?? '${context.provider.runtimeType}';
  }
}
