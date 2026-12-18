import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bumped whenever transactions are added, edited or deleted.
///
/// The main tabs live in an IndexedStack and keep their state, so without
/// this, Home would keep showing old totals after you log something.
final transactionsVersionProvider = StateProvider<int>((ref) => 0);

extension TransactionsChanged on WidgetRef {
  void notifyTransactionsChanged() {
    read(transactionsVersionProvider.notifier).state++;
  }
}
