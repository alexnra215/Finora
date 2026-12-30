import 'dates.dart';
import 'ledger.dart';
import 'models.dart';
import 'money.dart';

/// Batas belanja tambahan di luar alokasi per pos. Nol berarti tidak dipakai.
class BudgetLimits {
  const BudgetLimits({
    this.daily = 0,
    this.weekly = 0,
    this.categories = const {},
    this.thresholds = defaultThresholds,
  });

  static const defaultThresholds = [50, 75, 90, 100];

  final int daily;
  final int weekly;

  /// ID kategori → batas per bulan.
  final Map<String, int> categories;

  /// Persentase pemicu peringatan, terurut naik.
  final List<int> thresholds;

  /// Menerima "50, 75, 90, 100"; null bila tidak valid.
  static List<int>? parseThresholds(String text) {
    final values = <int>{};
    for (final part in text.split(',')) {
      final value = int.tryParse(part.trim());
      if (value == null || value < 1 || value > 100) return null;
      values.add(value);
    }
    return values.toList()..sort();
  }
}

/// Satu anggaran yang dipantau pada periode berjalan.
class BudgetWatch {
  const BudgetWatch(this.key, this.label, this.spent, this.limit);

  final String key;
  final String label;
  final int spent;
  final int limit;

  int get remaining => limit - spent;
  int get excess => spent > limit ? spent - limit : 0;
  int get percent => Money.percent(spent, limit);

  /// Ambang tertinggi yang sudah tercapai, atau null.
  int? reached(List<int> thresholds) {
    int? result;
    for (final t in thresholds) {
      // Perbandingan bilangan bulat: 49,9% belum dianggap 50%.
      if (spent * 100 >= limit * t && (result == null || t > result)) {
        result = t;
      }
    }
    return result;
  }
}

/// Semua anggaran belanja yang berlaku pada [today]. Tabungan dan investasi
/// tidak ikut karena merupakan target, bukan batas pengeluaran.
List<BudgetWatch> budgetWatches(
  Ledger ledger,
  List<Allocation> allocations,
  BudgetLimits limits,
  String today,
) {
  final month = Dates.monthKey(today);
  final monthRange = DateRange.month(month);
  final weekStart = Dates.weekStart(today);
  final result = <BudgetWatch>[];

  void add(String key, String label, int spent, int limit) {
    if (limit > 0) result.add(BudgetWatch(key, label, spent, limit));
  }

  add(
    'daily',
    'Hari ini',
    ledger.totals(DateRange(today, today)).expense,
    limits.daily,
  );
  add(
    'weekly',
    'Minggu ini',
    ledger.totals(DateRange(weekStart, Dates.addDays(weekStart, 6))).expense,
    limits.weekly,
  );
  add(
    'monthly',
    'Total belanja bulan ini',
    ledger.totals(monthRange).expense,
    allocations
        .where((a) => a.bucket.isConsumption)
        .fold<int>(0, (sum, a) => sum + a.amount),
  );
  for (final s in ledger.budget(allocations, month)) {
    if (s.bucket.isConsumption) {
      add('bucket:${s.bucket.name}', s.bucket.label, s.used, s.limit);
    }
  }
  for (final entry in limits.categories.entries) {
    final category = ledger.categories[entry.key];
    if (category == null) continue;
    var spent = 0;
    for (final t in ledger.inRange(monthRange)) {
      if (t.type != TxType.expense || !t.countsToBalance) continue;
      final id = t.categoryId!;
      if (id == entry.key || ledger.rootCategory(id) == entry.key) {
        spent += t.amount;
      }
    }
    add('cat:${entry.key}', 'Kategori ${category.name}', spent, entry.value);
  }
  return result;
}

/// Anggaran yang baru melewati ambang, atau makin jauh melebihi batas,
/// dibandingkan keadaan sebelumnya.
List<BudgetWatch> newlyReached(
  List<BudgetWatch> before,
  List<BudgetWatch> after,
  List<int> thresholds,
) {
  final previous = {for (final w in before) w.key: w};
  return after.where((w) {
    final level = w.reached(thresholds);
    final old = previous[w.key];
    if (old != null && w.excess > old.excess) return true;
    if (level == null) return false;
    final oldLevel = old?.reached(thresholds);
    return oldLevel == null || level > oldLevel;
  }).toList();
}

/// Jumlah hari tersisa di bulan itu, termasuk hari ini.
int daysLeftInMonth(String today) {
  final last = DateRange.month(Dates.monthKey(today)).to!;
  return Dates.parse(last).difference(Dates.parse(today)).inDays + 1;
}
