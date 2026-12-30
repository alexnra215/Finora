import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import '../widgets/budget_alert.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'allocations.dart';
import 'budget_limits.dart';
import 'goals.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Anggaran & tabungan'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Anggaran'),
              Tab(text: 'Tabungan'),
            ],
          ),
        ),
        body: const TabBarView(children: [_Budgets(), GoalList()]),
      ),
    );
  }
}

class _Budgets extends StatelessWidget {
  const _Budgets();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final watches = currentBudgetWatches(state);
    final thresholds = state.data.limits.thresholds;
    final today = Dates.ymd(DateTime.now());
    final days = daysLeftInMonth(today);

    String note(BudgetWatch w) {
      if (w.excess > 0) return 'Melebihi ${money(context, w.excess)}';
      final level = w.reached(thresholds);
      final status = level == null ? 'Aman' : 'Sudah melewati $level%';
      final rest = 'sisa ${money(context, w.remaining)}';
      if (w.key == 'monthly') {
        return '$status · $rest, sekitar '
            '${money(context, w.remaining ~/ days)} per hari ($days hari lagi)';
      }
      return '$status · $rest';
    }

    void open(Widget screen) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: Dates.monthLabel(Dates.monthKey(today)),
          child: watches.isEmpty
              ? const EmptyState('Belum ada anggaran.')
              : HorizontalBars([
                  for (final w in watches)
                    BarItem(w.label, w.spent, max: w.limit, note: note(w)),
                ]),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: const Icon(Icons.tune),
          label: const Text('Batas harian, mingguan, kategori'),
          onPressed: () => open(const BudgetLimitsScreen()),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.pie_chart_outline),
          label: const Text('Alokasi per pos'),
          onPressed: () => open(const AllocationScreen()),
        ),
      ],
    );
  }
}
