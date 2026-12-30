import 'dates.dart';
import 'models.dart';

/// Mengembalikan daftar kesalahan dalam Bahasa Indonesia; kosong bila valid.
List<String> validateTxn(
  Txn t,
  Map<String, Account> accounts,
  Map<String, Category> categories,
) {
  final errors = <String>[];
  if (t.amount <= 0) errors.add('Nominal harus lebih dari nol.');
  if (!Dates.isValidDate(t.date)) errors.add('Tanggal tidak valid.');
  if (!Dates.isValidTime(t.time)) errors.add('Jam tidak valid.');

  final source = t.sourceAccountId;
  final destination = t.destinationAccountId;
  if (source != null && !accounts.containsKey(source)) {
    errors.add('Rekening sumber tidak ditemukan.');
  }
  if (destination != null && !accounts.containsKey(destination)) {
    errors.add('Rekening tujuan tidak ditemukan.');
  }

  if (t.type == TxType.transfer) {
    if (source == null || destination == null) {
      errors.add('Pilih rekening sumber dan tujuan.');
    } else if (source == destination) {
      errors.add('Rekening sumber dan tujuan harus berbeda.');
    }
    if (t.categoryId != null) errors.add('Transfer tidak memakai kategori.');
    return errors;
  }

  if (t.type == TxType.income && (destination == null || source != null)) {
    errors.add('Pilih rekening penerima.');
  }
  if (t.type == TxType.expense && (source == null || destination != null)) {
    errors.add('Pilih rekening pembayar.');
  }
  final category = categories[t.categoryId];
  if (category == null) {
    errors.add('Pilih kategori.');
  } else if (category.kind != t.type) {
    errors.add('Kategori tidak sesuai dengan jenis transaksi.');
  }
  return errors;
}

class Totals {
  const Totals({this.income = 0, this.expense = 0, this.transfer = 0});

  final int income;
  final int expense;
  final int transfer;

  /// Arus kas bersih: pemasukan eksternal − pengeluaran eksternal.
  int get net => income - expense;

  static Totals of(Iterable<Txn> transactions) {
    var income = 0, expense = 0, transfer = 0;
    for (final t in transactions) {
      if (!t.countsToBalance) continue;
      switch (t.type) {
        case TxType.income:
          income += t.amount;
        case TxType.expense:
          expense += t.amount;
        case TxType.transfer:
          transfer += t.amount;
      }
    }
    return Totals(income: income, expense: expense, transfer: transfer);
  }
}

class BucketStatus {
  const BucketStatus(this.bucket, this.limit, this.used);

  final Bucket bucket;
  final int limit;
  final int used;

  int get remaining => limit - used;
}

/// Satu-satunya sumber perhitungan saldo dan ringkasan. Saldo tidak pernah
/// disimpan, selalu dihitung ulang dari riwayat lengkap.
class Ledger {
  Ledger({
    required List<Account> accounts,
    required List<Category> categories,
    required List<Txn> transactions,
  }) : accounts = {for (final a in accounts) a.id: a},
       categories = {for (final c in categories) c.id: c},
       transactions = List.unmodifiable(
         transactions.where((t) => !t.isDeleted),
       ) {
    for (final a in accounts) {
      _balances[a.id] = a.openingBalance;
    }
    for (final t in this.transactions) {
      if (!t.countsToBalance) continue;
      final source = t.sourceAccountId;
      final destination = t.destinationAccountId;
      if (source != null) {
        _balances[source] = (_balances[source] ?? 0) - t.amount;
      }
      if (destination != null) {
        _balances[destination] = (_balances[destination] ?? 0) + t.amount;
      }
    }
  }

  final Map<String, Account> accounts;
  final Map<String, Category> categories;
  final List<Txn> transactions;
  final Map<String, int> _balances = {};

  int balance(String accountId) => _balances[accountId] ?? 0;

  /// Total saldo untuk jenis rekening tertentu, termasuk rekening diarsipkan
  /// agar uang tidak hilang dari ringkasan.
  int totalBalance(Set<AccountType> types) => accounts.values
      .where((a) => types.contains(a.type))
      .fold(0, (sum, a) => sum + balance(a.id));

  Iterable<Txn> inRange(DateRange range) =>
      transactions.where((t) => range.contains(t.date));

  Totals totals([DateRange range = const DateRange()]) =>
      Totals.of(inRange(range));

  /// ID kategori induk teratas.
  String rootCategory(String id) {
    var current = id;
    final seen = <String>{};
    while (seen.add(current)) {
      final parent = categories[current]?.parentId;
      if (parent == null) break;
      current = parent;
    }
    return current;
  }

  /// Jumlah per kategori induk, terurut dari terbesar.
  List<MapEntry<String, int>> byCategory(TxType kind, DateRange range) {
    final result = <String, int>{};
    for (final t in inRange(range)) {
      if (t.type != kind || !t.countsToBalance) continue;
      final id = rootCategory(t.categoryId!);
      result[id] = (result[id] ?? 0) + t.amount;
    }
    return result.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  /// Uang bersih yang dipindahkan ke kelompok rekening [types] dari luar
  /// kelompok itu (setoran − penarikan). Bukan pengeluaran.
  int netTransferInto(Set<AccountType> types, DateRange range) {
    var sum = 0;
    for (final t in inRange(range)) {
      if (t.type != TxType.transfer || !t.countsToBalance) continue;
      final from = types.contains(accounts[t.sourceAccountId]?.type);
      final to = types.contains(accounts[t.destinationAccountId]?.type);
      if (to && !from) sum += t.amount;
      if (from && !to) sum -= t.amount;
    }
    return sum;
  }

  /// Pos anggaran sebuah kategori; subkategori mewarisi pos induknya.
  Bucket bucketOf(String categoryId) {
    final own = categories[categoryId]?.bucket;
    if (own != null) return own;
    return categories[rootCategory(categoryId)]?.bucket ?? Bucket.living;
  }

  List<BucketStatus> budget(List<Allocation> allocations, String monthKey) {
    final range = DateRange.month(monthKey);
    final spent = <Bucket, int>{};
    for (final t in inRange(range)) {
      if (t.type != TxType.expense || !t.countsToBalance) continue;
      final bucket = bucketOf(t.categoryId!);
      spent[bucket] = (spent[bucket] ?? 0) + t.amount;
    }
    spent[Bucket.savings] = netTransferInto(AccountType.saving, range);
    spent[Bucket.investment] = netTransferInto({AccountType.investment}, range);
    return [
      for (final a in allocations)
        BucketStatus(a.bucket, a.amount, spent[a.bucket] ?? 0),
    ];
  }

  /// Sisa anggaran belanja bulan ini. Semua pengeluaran dihitung; tabungan dan
  /// investasi tidak.
  int consumptionRemaining(List<Allocation> allocations, String monthKey) {
    final limit = allocations
        .where((a) => a.bucket.isConsumption)
        .fold(0, (sum, a) => sum + a.amount);
    return limit - totals(DateRange.month(monthKey)).expense;
  }
}
