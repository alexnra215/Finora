import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'transaction_detail.dart';
import 'transaction_form.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenHistory,
    required this.onOpenBudget,
  });

  final VoidCallback onOpenHistory;
  final VoidCallback onOpenBudget;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final ledger = state.ledger;
    final profile = state.data.profile!;
    final allocations = state.data.allocations;
    final month = Dates.monthKey(Dates.ymd(DateTime.now()));
    final range = DateRange.month(month);
    final totals = ledger.totals(range);

    final limit = allocations
        .where((a) => a.bucket.isConsumption)
        .fold<int>(0, (sum, a) => sum + a.amount);
    final remaining = ledger.consumptionRemaining(allocations, month);

    final flows = [
      for (var i = 5; i >= 0; i--)
        () {
          final key = Dates.shiftMonth(month, -i);
          final t = ledger.totals(DateRange.month(key));
          return MonthFlow(Dates.monthShort(key), t.income, t.expense);
        }(),
    ];
    final thresholds = state.data.limits.thresholds;
    final warnings =
        budgetWatches(
            ledger,
            allocations,
            state.data.limits,
            Dates.ymd(DateTime.now()),
          ).where((w) => w.reached(thresholds) != null).toList()
          ..sort((a, b) => b.percent.compareTo(a.percent));
    final categories = ledger.byCategory(TxType.expense, range);
    final accounts = state.data.accounts.where((a) => !a.archived).toList();
    final recent = searchHistory(
      ledger,
      const HistoryFilter(),
      TxSort.newest,
    ).take(5);

    Widget action(String label, IconData icon, VoidCallback onTap) => Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              CircleAvatar(
                backgroundColor: FinoraColors.navy,
                foregroundColor: FinoraColors.gold,
                child: Icon(icon),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );

    Widget stat(String label, int value, [Color? color]) => Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 4),
              FittedBox(
                child: Text(
                  money(context, value),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(
        title: Text(profile.name.isEmpty ? 'FINORA' : 'Halo, ${profile.name}'),
        actions: [
          IconButton(
            tooltip: state.hideBalances
                ? 'Tampilkan saldo'
                : 'Sembunyikan saldo',
            icon: Icon(
              state.hideBalances
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
            onPressed: () => state.run(
              (repo) => repo.saveProfile(
                profile.copyWith(hideBalances: !profile.hideBalances),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: FinoraColors.navy,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: FinoraColors.gold.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total saldo tersedia',
                  style: TextStyle(color: FinoraColors.ivory),
                ),
                const SizedBox(height: 6),
                Text(
                  money(context, ledger.totalBalance(AccountType.spendable)),
                  style: const TextStyle(
                    color: FinoraColors.gold,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (warnings.isNotEmpty) ...[
            gap,
            Card(
              child: ListTile(
                leading: Icon(
                  Icons.warning_amber_rounded,
                  color: FinoraColors.expense(context),
                ),
                title: const Text('Peringatan anggaran'),
                subtitle: Text(
                  [
                    for (final w in warnings.take(3))
                      '${w.label}: ${w.percent}% terpakai',
                  ].join('\n'),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: onOpenBudget,
              ),
            ),
          ],
          gap,
          Row(
            children: [
              stat(
                'Pemasukan bulan ini',
                totals.income,
                FinoraColors.income(context),
              ),
              const SizedBox(width: 8),
              stat(
                'Pengeluaran bulan ini',
                totals.expense,
                FinoraColors.expense(context),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              stat('Tabungan', ledger.totalBalance({AccountType.savings})),
              const SizedBox(width: 8),
              stat(
                'Dana darurat',
                ledger.totalBalance({AccountType.emergency}),
              ),
              const SizedBox(width: 8),
              stat('Investasi', ledger.totalBalance({AccountType.investment})),
            ],
          ),
          gap,
          SectionCard(
            title: 'Sisa anggaran belanja',
            child: HorizontalBars([
              BarItem(
                'Terpakai',
                totals.expense,
                max: limit,
                note: remaining >= 0
                    ? 'Sisa ${money(context, remaining)}'
                    : 'Melebihi anggaran ${money(context, -remaining)}',
              ),
            ]),
          ),
          gap,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              action(
                'Pemasukan',
                Icons.south_west,
                () => openTransactionForm(context, TxType.income),
              ),
              action(
                'Pengeluaran',
                Icons.north_east,
                () => openTransactionForm(context, TxType.expense),
              ),
              action(
                'Transfer',
                Icons.swap_horiz,
                () => openTransactionForm(context, TxType.transfer),
              ),
              action('Riwayat', Icons.history, onOpenHistory),
            ],
          ),
          gap,
          SectionCard(
            title: 'Pemasukan vs pengeluaran',
            child: IncomeExpenseChart(flows),
          ),
          gap,
          SectionCard(
            title: 'Progres bulan ${Dates.monthLabel(month)}',
            child: HorizontalBars([
              for (final s in ledger.budget(allocations, month))
                BarItem(s.bucket.label, s.used, max: s.limit),
            ]),
          ),
          gap,
          SectionCard(
            title: 'Pengeluaran per kategori',
            child: categories.isEmpty
                ? const EmptyState('Belum ada pengeluaran bulan ini.')
                : HorizontalBars([
                    for (final e in categories.take(6))
                      BarItem(
                        ledger.categories[e.key]?.name ?? 'Lainnya',
                        e.value,
                        note: shareNote(e.value, totals.expense),
                      ),
                  ]),
          ),
          gap,
          SectionCard(
            title: 'Saldo per rekening',
            child: HorizontalBars([
              for (final a in accounts) BarItem(a.name, ledger.balance(a.id)),
            ]),
          ),
          gap,
          SectionCard(
            title: 'Transaksi terbaru',
            child: recent.isEmpty
                ? const EmptyState(
                    'Belum ada transaksi. Ketuk "Catat" untuk memulai.',
                  )
                : Column(
                    children: [
                      for (final t in recent)
                        TxnTile(
                          t,
                          showDate: true,
                          onTap: () => openTransactionDetail(context, t.id),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
