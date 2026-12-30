// Penguji tanpa dependensi: `dart run test/run_tests.dart`
import 'dart:io';

import 'package:finora_core/finora_core.dart';

var _passed = 0;
final _failures = <String>[];

void test(String name, void Function() body) {
  try {
    body();
    _passed++;
  } catch (e) {
    _failures.add('$name\n    $e');
  }
}

void expect(Object? actual, Object? expected) {
  if ('$actual' != '$expected') {
    throw 'diharapkan $expected, didapat $actual';
  }
}

const now = '2026-12-29T00:00:00Z';
int rp(int v) => Money.fromRupiah(v);

Account acc(String id, AccountType type, [int opening = 0]) => Account(
  id: id,
  name: id,
  type: type,
  openingBalance: rp(opening),
  createdAt: now,
  updatedAt: now,
);

var _seq = 0;
Txn tx(
  TxType type,
  int amount, {
  String? from,
  String? to,
  String? cat,
  String date = '2026-12-10',
  String time = '12:00',
  TxStatus status = TxStatus.confirmed,
  String? deletedAt,
  String description = '',
}) {
  return Txn(
    id: 'tx${(_seq++).toString().padLeft(3, '0')}',
    type: type,
    status: status,
    amount: rp(amount),
    date: date,
    time: time,
    categoryId: cat,
    sourceAccountId: from,
    destinationAccountId: to,
    description: description,
    deletedAt: deletedAt,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  final accounts = [
    acc('bri', AccountType.bank, 1000000),
    acc('seabank', AccountType.bank),
    acc('gopay', AccountType.ewallet, 50000),
    acc('nabung', AccountType.savings),
    acc('darurat', AccountType.emergency),
    acc('invest', AccountType.investment),
  ];
  final txns = [
    tx(
      TxType.income,
      3000000,
      to: 'bri',
      cat: 'inc_salary',
      date: '2026-12-01',
      description: 'Gaji',
    ),
    tx(TxType.transfer, 500000, from: 'bri', to: 'seabank'),
    tx(
      TxType.expense,
      2500,
      from: 'bri',
      cat: feeCategoryId,
      description: 'Biaya transfer',
    ),
    tx(
      TxType.expense,
      35000,
      from: 'gopay',
      cat: 'exp_food',
      description: 'Nasi Padang',
    ),
    tx(
      TxType.expense,
      350000,
      from: 'seabank',
      cat: 'exp_entertainment',
      date: '2026-12-15',
    ),
    tx(TxType.expense, 300000, from: 'bri', cat: 'exp_family'),
    tx(TxType.transfer, 450000, from: 'bri', to: 'nabung'),
    tx(TxType.transfer, 100000, from: 'nabung', to: 'darurat'),
    tx(TxType.transfer, 50000, from: 'darurat', to: 'bri'),
    tx(TxType.transfer, 150000, from: 'bri', to: 'invest'),
    tx(
      TxType.expense,
      999999,
      from: 'bri',
      cat: 'exp_food',
      status: TxStatus.pending,
    ),
    tx(TxType.expense, 888888, from: 'bri', cat: 'exp_food', deletedAt: now),
    tx(
      TxType.expense,
      20000,
      from: 'gopay',
      cat: 'exp_food',
      date: '2026-11-30',
    ),
  ];
  final ledger = Ledger(
    accounts: accounts,
    categories: defaultCategories,
    transactions: txns,
  );
  final december = DateRange.month('2026-12');

  test('format rupiah', () {
    expect(Money.format(rp(3000000)), 'Rp3.000.000');
    expect(Money.format(-rp(1500)), '-Rp1.500');
    expect(Money.format(123450), 'Rp1.234,50');
    expect(Money.format(0), 'Rp0');
    expect(Money.compact(rp(1800000)), 'Rp1,8 jt');
    expect(Money.compact(rp(450000)), 'Rp450 rb');
  });

  test('parse rupiah', () {
    expect(Money.parse('3000000'), rp(3000000));
    expect(Money.parse('Rp 3.000.000'), rp(3000000));
    expect(Money.parse('1.234,5'), 123450);
    for (final bad in [
      '',
      '-5',
      '1.5',
      '1,000,000',
      'abc',
      '1.00.000',
      '1,234',
    ]) {
      expect('$bad=${Money.parse(bad)}', '$bad=null');
    }
  });

  test('format saat mengetik', () {
    expect(Money.formatTyping('3000000'), '3.000.000');
    expect(Money.formatTyping('0007'), '7');
    expect(Money.formatTyping('1234,567'), '1.234,56');
    expect(Money.formatTyping(','), '0,');
    expect(Money.formatTyping(''), '');
  });

  test('alokasi 60/15/10/10/5', () {
    expect(
      suggestedAllocations(rp(3000000)).map((a) => a.amount ~/ 100).toList(),
      [1800000, 450000, 300000, 300000, 150000],
    );
    final odd = suggestedAllocations(1000001);
    expect(odd.fold<int>(0, (s, a) => s + a.amount), 1000001);
  });

  test('saldo = awal + masuk − keluar; tertunda dan terhapus diabaikan', () {
    expect(
      ledger.balance('bri') ~/ 100,
      1000000 + 3000000 - 500000 - 2500 - 300000 - 450000 + 50000 - 150000,
    );
    expect(ledger.balance('seabank') ~/ 100, 500000 - 350000);
    expect(ledger.balance('gopay') ~/ 100, 50000 - 35000 - 20000);
    expect(ledger.balance('nabung') ~/ 100, 350000);
  });

  test('transfer bukan pemasukan atau pengeluaran', () {
    final t = ledger.totals(december);
    expect(t.income ~/ 100, 3000000);
    expect(t.expense ~/ 100, 2500 + 35000 + 350000 + 300000);
    expect(t.transfer ~/ 100, 1250000);
    expect(t.net, t.income - t.expense);
  });

  test('rekonsiliasi: total saldo = saldo awal + arus kas bersih', () {
    final total = ledger.totalBalance(AccountType.values.toSet());
    final opening = accounts.fold<int>(0, (s, a) => s + a.openingBalance);
    expect(total, opening + ledger.totals().net);
  });

  test('tabungan dan investasi dihitung terpisah', () {
    expect(ledger.netTransferInto(AccountType.saving, december) ~/ 100, 400000);
    expect(
      ledger.netTransferInto({AccountType.investment}, december) ~/ 100,
      150000,
    );
  });

  test('status anggaran per pos', () {
    final allocations = suggestedAllocations(rp(3000000));
    final status = {
      for (final s in ledger.budget(allocations, '2026-12'))
        s.bucket: s.used ~/ 100,
    };
    expect(status[Bucket.living], 37500);
    expect(status[Bucket.entertainment], 350000);
    expect(status[Bucket.family], 300000);
    expect(status[Bucket.savings], 400000);
    expect(status[Bucket.investment], 150000);
    expect(
      ledger.consumptionRemaining(allocations, '2026-12') ~/ 100,
      2400000 - 687500,
    );
  });

  test('subkategori digabung ke induk dan mewarisi pos anggaran', () {
    const sub = Category(
      id: 'sub',
      parentId: 'exp_entertainment',
      kind: TxType.expense,
      name: 'Game',
    );
    final l = Ledger(
      accounts: accounts,
      categories: [...defaultCategories, sub],
      transactions: [tx(TxType.expense, 10, from: 'bri', cat: 'sub')],
    );
    expect(
      l.byCategory(TxType.expense, december).single.key,
      'exp_entertainment',
    );
    expect(l.bucketOf('sub'), Bucket.entertainment);
    final found = searchHistory(
      l,
      const HistoryFilter(categoryId: 'exp_entertainment'),
      TxSort.newest,
    );
    expect(found.length, 1);
  });

  test('pencarian, filter, dan urutan', () {
    List<Txn> find(HistoryFilter f, [TxSort s = TxSort.newest]) =>
        searchHistory(ledger, f, s);
    expect(find(const HistoryFilter()).length, 12);
    expect(find(const HistoryFilter(query: 'padang')).length, 1);
    expect(find(const HistoryFilter(query: '35.000')).length, 1);
    expect(find(const HistoryFilter(accountId: 'gopay')).length, 2);
    expect(find(const HistoryFilter(type: TxType.transfer)).length, 5);
    expect(find(HistoryFilter(range: december)).length, 11);
    expect(
      find(const HistoryFilter(), TxSort.highest).first.amount ~/ 100,
      3000000,
    );
    expect(
      find(const HistoryFilter(), TxSort.lowest).first.amount ~/ 100,
      2500,
    );
    expect(find(const HistoryFilter(), TxSort.oldest).first.date, '2026-11-30');
  });

  test('pengelompokan harian, mingguan, bulanan', () {
    final sorted = searchHistory(ledger, const HistoryFilter(), TxSort.newest);
    expect(groupHistory(sorted, GroupPeriod.day).first.key, '2026-12-15');
    expect(groupHistory(sorted, GroupPeriod.week).map((g) => g.key).toList(), [
      '2026-12-14',
      '2026-12-07',
      '2026-11-30',
    ]);
    final months = groupHistory(sorted, GroupPeriod.month);
    expect(months.map((g) => g.label).toList(), [
      'Desember 2026',
      'November 2026',
    ]);
    expect(months.last.totals.expense ~/ 100, 20000);
  });

  test('tanggal', () {
    expect(Dates.long('2026-12-29'), 'Selasa, 29 Desember 2026');
    expect(Dates.short('2026-12-29'), '29/12/2026');
    expect(Dates.isValidDate('2026-02-30'), false);
    expect(Dates.isValidTime('24:00'), false);
    expect(Dates.shiftMonth('2026-12', 1), '2027-01');
    expect(Dates.shiftMonth('2027-01', -1), '2026-12');
    expect(DateRange.month('2028-02').to, '2028-02-29');
  });

  test('validasi transaksi', () {
    final a = ledger.accounts, c = ledger.categories;
    expect(validateTxn(txns[0], a, c), []);
    expect(validateTxn(txns[1], a, c), []);
    expect(validateTxn(tx(TxType.transfer, 1, from: 'bri', to: 'bri'), a, c), [
      'Rekening sumber dan tujuan harus berbeda.',
    ]);
    expect(
      validateTxn(tx(TxType.expense, 0, from: 'bri', cat: 'exp_food'), a, c),
      ['Nominal harus lebih dari nol.'],
    );
    expect(
      validateTxn(tx(TxType.expense, 1, from: 'bri', cat: 'inc_salary'), a, c),
      ['Kategori tidak sesuai dengan jenis transaksi.'],
    );
  });

  test('serialisasi bolak-balik', () {
    for (final t in txns) {
      expect(Txn.fromMap(t.toMap()).toMap(), t.toMap());
    }
    for (final c in defaultCategories) {
      expect(Category.fromMap(c.toMap()).toMap(), c.toMap());
    }
    expect(
      Account.fromMap(accounts.first.toMap()).toMap(),
      accounts.first.toMap(),
    );
  });

  test('ID unik', () {
    expect({for (var i = 0; i < 2000; i++) newId()}.length, 2000);
  });

  final allocations = suggestedAllocations(rp(3000000));
  const limits = BudgetLimits(
    daily: 100000000 ~/ 100 * 5, // Rp50.000
    categories: {'exp_food': 3000000},
  ); // Rp30.000

  test('pantauan anggaran harian, pos, kategori', () {
    final w = {
      for (final x in budgetWatches(ledger, allocations, limits, '2026-12-10'))
        x.key: x,
    };
    expect(w['daily']!.spent ~/ 100, 687500 - 350000);
    expect(w['bucket:entertainment']!.excess ~/ 100, 50000);
    expect(w['cat:exp_food']!.spent ~/ 100, 35000);
    expect(w['cat:exp_food']!.percent, 117);
    expect(w.containsKey('weekly'), false);
    expect(w.containsKey('bucket:savings'), false);
  });

  test('ambang peringatan', () {
    const t = BudgetLimits.defaultThresholds;
    expect(const BudgetWatch('k', 'k', 499, 1000).reached(t), null);
    expect(const BudgetWatch('k', 'k', 500, 1000).reached(t), 50);
    expect(const BudgetWatch('k', 'k', 1200, 1000).reached(t), 100);
    List<BudgetWatch> at(int spent) => [BudgetWatch('k', 'k', spent, 1000)];
    expect(newlyReached(at(400), at(800), t).length, 1);
    expect(newlyReached(at(800), at(850), t).length, 0);
    expect(newlyReached(at(1100), at(1200), t).length, 1);
    expect(newlyReached(at(1200), at(1200), t).length, 0);
    expect(BudgetLimits.parseThresholds('90, 50,100'), [50, 90, 100]);
    expect(BudgetLimits.parseThresholds('0,50'), null);
    expect(BudgetLimits.parseThresholds(''), null);
    expect(daysLeftInMonth('2026-12-30'), 2);
  });

  final goal = SavingsGoal(
    id: 'g',
    name: 'Darurat',
    accountId: 'nabung',
    target: rp(1000000),
    targetDate: '2027-04-30',
    monthlyContribution: rp(200000),
    createdAt: now,
    updatedAt: now,
  );
  Contribution contribution(int amount, [String? txId]) => Contribution(
    id: newId(),
    goalId: 'g',
    transactionId: txId,
    amount: rp(amount),
    date: '2026-12-01',
    createdAt: now,
  );

  test('progres tujuan mengikuti transaksi', () {
    final setor = tx(TxType.transfer, 250000, from: 'bri', to: 'nabung');
    final tarik = tx(TxType.transfer, 50000, from: 'nabung', to: 'bri');
    final hapus = tx(
      TxType.transfer,
      900000,
      from: 'bri',
      to: 'nabung',
      deletedAt: now,
    );
    final entries = goalEntries(
      'g',
      [
        contribution(100000),
        contribution(1, setor.id), // nominal mengikuti transaksi
        contribution(-1, tarik.id),
        contribution(900000, hapus.id),
      ],
      [setor, tarik, hapus],
    );
    final p = GoalProgress(goal, entries, '2026-12-30');
    expect(p.saved ~/ 100, 300000);
    expect(p.remaining ~/ 100, 700000);
    expect(p.percent, 30);
    expect(p.monthsNeeded, 4);
    expect(p.estimatedMonth, '2027-04');
    expect(p.suggestedMonthly! ~/ 100, 175000);
    expect(SavingsGoal.fromMap(goal.toMap()).toMap(), goal.toMap());
  });

  stdout.writeln('$_passed lulus, ${_failures.length} gagal');
  for (final f in _failures) {
    stdout.writeln('GAGAL: $f');
  }
  if (_failures.isNotEmpty) exitCode = 1;
}
