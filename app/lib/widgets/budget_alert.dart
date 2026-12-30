import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import 'common.dart';

List<BudgetWatch> currentBudgetWatches(AppState state) => budgetWatches(
  state.ledger,
  state.data.allocations,
  state.data.limits,
  Dates.ymd(DateTime.now()),
);

/// Memberi tahu bila sebuah transaksi membuat anggaran melewati ambang.
Future<void> showBudgetAlert(
  BuildContext context,
  List<BudgetWatch> before,
) async {
  final state = AppScope.of(context);
  final crossed = newlyReached(
    before,
    currentBudgetWatches(state),
    state.data.limits.thresholds,
  );
  if (crossed.isEmpty) return;
  final balance = state.ledger.totalBalance(AccountType.spendable);
  final over = crossed.any((w) => w.excess > 0);

  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded),
      title: Text(over ? 'Anggaran terlampaui' : 'Peringatan anggaran'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final w in crossed) ...[
              Text(w.label, style: Theme.of(context).textTheme.titleSmall),
              Text(
                'Terpakai ${money(context, w.spent)} dari '
                '${money(context, w.limit)} (${w.percent}%)',
              ),
              Text(
                w.excess > 0
                    ? 'Kelebihan ${money(context, w.excess)}'
                    : 'Sisa ${money(context, w.remaining)}',
              ),
              const SizedBox(height: 12),
            ],
            Text('Saldo tersedia: ${money(context, balance)}'),
            const SizedBox(height: 8),
            Text(
              over
                  ? 'Saran: tunda belanja yang tidak penting sampai periode '
                        'berikutnya, atau sesuaikan alokasi dari pos lain.'
                  : 'Saran: utamakan kebutuhan pokok untuk sisa periode ini.',
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Mengerti'),
        ),
      ],
    ),
  );
}
