import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../theme.dart';
import 'common.dart';

class MonthFlow {
  const MonthFlow(this.label, this.income, this.expense);

  final String label;
  final int income;
  final int expense;
}

/// Grafik batang pemasukan dan pengeluaran per bulan.
class IncomeExpenseChart extends StatelessWidget {
  const IncomeExpenseChart(this.months, {super.key});

  final List<MonthFlow> months;

  @override
  Widget build(BuildContext context) {
    final peak = months.fold<int>(1, (m, f) {
      final high = f.income > f.expense ? f.income : f.expense;
      return high > m ? high : m;
    });
    Widget bar(int value, Color color) => Container(
      width: 12,
      height: value <= 0 ? 0 : 4 + 116 * value / peak,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      ),
    );
    Widget legend(String label, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, color: color),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
    final income = FinoraColors.income(context);
    final expense = FinoraColors.expense(context);
    return Column(
      children: [
        SizedBox(
          height: 144,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final month in months)
                Expanded(
                  child: Semantics(
                    label:
                        '${month.label}: pemasukan '
                        '${money(context, month.income)}, pengeluaran '
                        '${money(context, month.expense)}',
                    child: Tooltip(
                      message:
                          'Masuk ${money(context, month.income)}\n'
                          'Keluar ${money(context, month.expense)}',
                      triggerMode: TooltipTriggerMode.tap,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              bar(month.income, income),
                              const SizedBox(width: 3),
                              bar(month.expense, expense),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(month.label),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          children: [
            legend('Pemasukan', income),
            legend('Pengeluaran', expense),
          ],
        ),
      ],
    );
  }
}

class BarItem {
  const BarItem(this.label, this.value, {this.max, this.note});

  final String label;
  final int value;

  /// Batas batang; bila kosong memakai nilai terbesar dalam daftar.
  final int? max;
  final String? note;
}

class HorizontalBars extends StatelessWidget {
  const HorizontalBars(this.items, {super.key, this.overIsBad = true});

  final List<BarItem> items;

  /// Untuk anggaran, melampaui batas itu buruk; untuk tabungan tidak.
  final bool overIsBad;

  @override
  Widget build(BuildContext context) {
    final peak = items.fold<int>(1, (m, i) => i.value > m ? i.value : m);
    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(item.label)),
                    Text(
                      item.max == null
                          ? money(context, item.value)
                          : '${money(context, item.value)} / '
                                '${money(context, item.max!)}',
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: ratio(item.value, item.max ?? peak),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                  color: overIsBad && item.max != null && item.value > item.max!
                      ? FinoraColors.expense(context)
                      : FinoraColors.gold,
                ),
                if (item.note != null)
                  Text(
                    item.note!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  static double ratio(int value, int max) =>
      max <= 0 ? (value > 0 ? 1 : 0) : (value / max).clamp(0.0, 1.0).toDouble();
}

/// Label persentase untuk distribusi kategori.
String shareNote(int value, int total) =>
    '${Money.percent(value, total)}% dari total';
