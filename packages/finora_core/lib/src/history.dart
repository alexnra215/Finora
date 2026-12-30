import 'dates.dart';
import 'ledger.dart';
import 'models.dart';
import 'money.dart';

enum TxSort {
  newest('Terbaru'),
  oldest('Terlama'),
  highest('Nominal terbesar'),
  lowest('Nominal terkecil');

  const TxSort(this.label);
  final String label;

  bool get byDate => this == newest || this == oldest;
}

enum GroupPeriod {
  day('Harian'),
  week('Mingguan'),
  month('Bulanan');

  const GroupPeriod(this.label);
  final String label;
}

class HistoryFilter {
  const HistoryFilter({
    this.query = '',
    this.range = const DateRange(),
    this.type,
    this.categoryId,
    this.accountId,
  });

  final String query;
  final DateRange range;
  final TxType? type;
  final String? categoryId;
  final String? accountId;

  bool get isEmpty =>
      query.isEmpty &&
      range.from == null &&
      range.to == null &&
      type == null &&
      categoryId == null &&
      accountId == null;

  bool matches(Txn t, Ledger ledger) {
    if (t.isDeleted || !range.contains(t.date)) return false;
    if (type != null && t.type != type) return false;
    if (accountId != null &&
        t.sourceAccountId != accountId &&
        t.destinationAccountId != accountId) {
      return false;
    }
    if (categoryId != null) {
      final own = t.categoryId;
      if (own == null) return false;
      if (own != categoryId && ledger.rootCategory(own) != categoryId) {
        return false;
      }
    }
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final haystack = [
      t.description,
      t.notes,
      ledger.categories[t.categoryId]?.name,
      ledger.accounts[t.sourceAccountId]?.name,
      ledger.accounts[t.destinationAccountId]?.name,
      Money.format(t.amount, symbol: false),
      '${t.amount ~/ Money.scale}',
    ].whereType<String>().join('\n').toLowerCase();
    return haystack.contains(q);
  }
}

class TxGroup {
  TxGroup(this.key, this.label, this.items) : totals = Totals.of(items);

  final String key;
  final String label;
  final List<Txn> items;
  final Totals totals;
}

List<Txn> searchHistory(Ledger ledger, HistoryFilter filter, TxSort sort) {
  String stamp(Txn t) => '${t.date} ${t.time} ${t.createdAt} ${t.id}';
  int newestFirst(Txn a, Txn b) => stamp(b).compareTo(stamp(a));
  int compare(Txn a, Txn b) {
    switch (sort) {
      case TxSort.newest:
        return newestFirst(a, b);
      case TxSort.oldest:
        return newestFirst(b, a);
      case TxSort.highest:
        final c = b.amount.compareTo(a.amount);
        return c != 0 ? c : newestFirst(a, b);
      case TxSort.lowest:
        final c = a.amount.compareTo(b.amount);
        return c != 0 ? c : newestFirst(a, b);
    }
  }

  return ledger.transactions.where((t) => filter.matches(t, ledger)).toList()
    ..sort(compare);
}

/// Mengelompokkan daftar yang sudah terurut menurut tanggal.
List<TxGroup> groupHistory(List<Txn> sorted, GroupPeriod period) {
  final groups = <String, List<Txn>>{};
  for (final t in sorted) {
    final key = switch (period) {
      GroupPeriod.day => t.date,
      GroupPeriod.week => Dates.weekStart(t.date),
      GroupPeriod.month => Dates.monthKey(t.date),
    };
    (groups[key] ??= []).add(t);
  }
  String label(String key) => switch (period) {
    GroupPeriod.day => Dates.long(key),
    GroupPeriod.week =>
      '${Dates.short(key)} – ${Dates.short(Dates.addDays(key, 6))}',
    GroupPeriod.month => Dates.monthLabel(key),
  };
  return [
    for (final e in groups.entries) TxGroup(e.key, label(e.key), e.value),
  ];
}
