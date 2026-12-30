import 'dates.dart';
import 'models.dart';

class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.accountId,
    required this.target,
    this.targetDate,
    this.monthlyContribution = 0,
    this.archived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;

  /// Rekening tempat uang tujuan ini disimpan.
  final String accountId;
  final int target;
  final String? targetDate;
  final int monthlyContribution;
  final bool archived;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'account_id': accountId,
    'target_amount': target,
    'target_date': targetDate,
    'monthly_contribution': monthlyContribution,
    'archived': archived ? 1 : 0,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory SavingsGoal.fromMap(Map<String, Object?> m) => SavingsGoal(
    id: m['id'] as String,
    name: m['name'] as String,
    accountId: m['account_id'] as String,
    target: m['target_amount'] as int,
    targetDate: m['target_date'] as String?,
    monthlyContribution: m['monthly_contribution'] as int,
    archived: m['archived'] == 1,
    createdAt: m['created_at'] as String,
    updatedAt: m['updated_at'] as String,
  );
}

/// Setoran (positif) atau penarikan (negatif). Bila terhubung ke transaksi,
/// nominal dan statusnya mengikuti transaksi tersebut.
class Contribution {
  const Contribution({
    required this.id,
    required this.goalId,
    this.transactionId,
    required this.amount,
    required this.date,
    required this.createdAt,
  });

  final String id;
  final String goalId;
  final String? transactionId;
  final int amount;
  final String date;
  final String createdAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'goal_id': goalId,
    'transaction_id': transactionId,
    'amount': amount,
    'occurred_date': date,
    'created_at': createdAt,
  };

  factory Contribution.fromMap(Map<String, Object?> m) => Contribution(
    id: m['id'] as String,
    goalId: m['goal_id'] as String,
    transactionId: m['transaction_id'] as String?,
    amount: m['amount'] as int,
    date: m['occurred_date'] as String,
    createdAt: m['created_at'] as String,
  );
}

class GoalEntry {
  const GoalEntry(this.amount, this.date, this.transaction);

  final int amount;
  final String date;
  final Txn? transaction;
}

/// Riwayat satu tujuan, terbaru dulu. Transaksi yang dihapus atau tertunda
/// tidak dihitung.
List<GoalEntry> goalEntries(
  String goalId,
  Iterable<Contribution> contributions,
  Iterable<Txn> transactions,
) {
  final byId = {for (final t in transactions) t.id: t};
  final result = <GoalEntry>[];
  for (final c in contributions) {
    if (c.goalId != goalId) continue;
    if (c.transactionId == null) {
      result.add(GoalEntry(c.amount, c.date, null));
      continue;
    }
    final t = byId[c.transactionId];
    if (t == null || !t.countsToBalance) continue;
    result.add(GoalEntry(c.amount.sign * t.amount, t.date, t));
  }
  return result..sort((a, b) => b.date.compareTo(a.date));
}

class GoalProgress {
  GoalProgress(this.goal, Iterable<GoalEntry> entries, this.today)
    : saved = entries.fold<int>(0, (sum, e) => sum + e.amount);

  final SavingsGoal goal;
  final String today;
  final int saved;

  int get remaining => saved >= goal.target ? 0 : goal.target - saved;

  /// Persentase dibulatkan ke bawah agar 100% berarti benar-benar tercapai.
  int get percent => saved <= 0 ? 0 : saved * 100 ~/ goal.target;

  /// Bulan yang dibutuhkan dengan setoran rutin; null bila belum diisi.
  int? get monthsNeeded {
    if (remaining == 0) return 0;
    final monthly = goal.monthlyContribution;
    return monthly <= 0 ? null : (remaining + monthly - 1) ~/ monthly;
  }

  /// `yyyy-MM` perkiraan tercapai, dihitung mulai bulan depan.
  String? get estimatedMonth {
    final months = monthsNeeded;
    // Lebih dari 100 tahun tidak bermakna sebagai perkiraan.
    return months == null || months > 1200
        ? null
        : Dates.shiftMonth(Dates.monthKey(today), months);
  }

  /// Setoran per bulan agar tercapai pada tanggal target.
  int? get suggestedMonthly {
    final date = goal.targetDate;
    if (date == null || remaining == 0) return null;
    final end = Dates.parse(date);
    final now = Dates.parse(today);
    var months = (end.year - now.year) * 12 + end.month - now.month;
    if (months < 1) months = 1;
    return (remaining + months - 1) ~/ months;
  }
}
