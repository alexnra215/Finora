import 'package:finora_core/finora_core.dart';
import 'package:flutter/widgets.dart';

import 'data/repository.dart';

class AppState extends ChangeNotifier {
  AppState(this.repository);

  final FinoraRepository repository;
  DataSnapshot _data = const DataSnapshot();
  Ledger _ledger = Ledger(accounts: [], categories: [], transactions: []);

  DataSnapshot get data => _data;
  Ledger get ledger => _ledger;
  bool get hideBalances => _data.profile?.hideBalances ?? false;

  Future<void> reload() async {
    _data = await repository.load();
    _ledger = Ledger(
      accounts: _data.accounts,
      categories: _data.categories,
      transactions: _data.transactions,
    );
    notifyListeners();
  }

  /// Menjalankan perubahan data lalu memuat ulang tampilan.
  Future<void> run(Future<void> Function(FinoraRepository) action) async {
    await action(repository);
    await reload();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
