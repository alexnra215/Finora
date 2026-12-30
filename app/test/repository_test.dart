import 'package:finora/data/database.dart';
import 'package:finora/data/repository.dart';
import 'package:finora_core/finora_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const now = '2026-12-29T00:00:00Z';

void main() {
  sqfliteFfiInit();
  late FinoraRepository repo;

  int rp(int v) => Money.fromRupiah(v);

  Txn txn(
    String id,
    TxType type,
    int amount, {
    String? from,
    String? to,
    String? cat,
  }) => Txn(
    id: id,
    type: type,
    amount: rp(amount),
    date: '2026-12-29',
    time: '10:00',
    sourceAccountId: from,
    destinationAccountId: to,
    categoryId: cat,
    createdAt: now,
    updatedAt: now,
  );

  Future<Ledger> ledger() async {
    final data = await repo.load();
    return Ledger(
      accounts: data.accounts,
      categories: data.categories,
      transactions: data.transactions,
    );
  }

  setUp(() async {
    repo = FinoraRepository(
      await openFinoraDatabase(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      ),
    );
    await repo.completeOnboarding(
      profile: const Profile(createdAt: now, updatedAt: now),
      accounts: [
        for (final a in defaultAccounts)
          Account(
            id: a.id,
            name: a.name,
            type: a.type,
            openingBalance: a.id == 'acc_bri' ? rp(1000000) : 0,
            createdAt: now,
            updatedAt: now,
          ),
      ],
      allocations: suggestedAllocations(rp(3000000)),
    );
  });

  tearDown(() => repo.db.close());

  test('onboarding tersimpan', () async {
    final data = await repo.load();
    expect(data.profile, isNotNull);
    expect(data.accounts.length, defaultAccounts.length);
    expect(data.categories.length, defaultCategories.length);
    expect(
      data.allocations.map((a) => a.amount).reduce((a, b) => a + b),
      rp(3000000),
    );
  });

  test('transfer dengan biaya: ubah, hapus, pulihkan', () async {
    final transfer = txn(
      't',
      TxType.transfer,
      200000,
      from: 'acc_bri',
      to: 'acc_seabank',
    );
    await repo.saveTransaction(transfer, fee: rp(2500));
    var l = await ledger();
    expect(l.balance('acc_bri'), rp(797500));
    expect(l.balance('acc_seabank'), rp(200000));
    expect(l.totals().expense, rp(2500));
    expect(l.totals().income, 0);

    await repo.saveTransaction(transfer, fee: rp(1000));
    l = await ledger();
    expect(l.transactions.length, 2);
    expect(l.balance('acc_bri'), rp(799000));

    await repo.setDeleted('t', deleted: true);
    expect((await ledger()).balance('acc_bri'), rp(1000000));
    expect((await repo.load()).deleted.length, 2);

    await repo.setDeleted('t', deleted: false);
    expect((await ledger()).balance('acc_bri'), rp(799000));

    final actions = (await repo.revisions('t')).map((r) => r.action).toList();
    expect(actions, ['restore', 'delete', 'update', 'create']);
  });

  test('menghapus biaya saja tidak menghapus transfernya', () async {
    await repo.saveTransaction(
      txn('t', TxType.transfer, 200000, from: 'acc_bri', to: 'acc_dana'),
      fee: rp(2500),
    );
    final fee = (await ledger()).transactions.firstWhere(
      (t) => t.type == TxType.expense,
    );
    await repo.setDeleted(fee.id, deleted: true);
    final l = await ledger();
    expect(l.transactions.single.id, 't');
    expect(l.balance('acc_bri'), rp(800000));
  });

  test('transaksi tidak valid ditolak dan tidak tersimpan', () async {
    await expectLater(
      repo.saveTransaction(txn('x', TxType.expense, 100, cat: 'exp_food')),
      throwsA(isA<ValidationException>()),
    );
    expect((await repo.load()).transactions, isEmpty);
  });

  test('batas anggaran tersimpan dan tidak terhapus oleh alokasi', () async {
    await repo.saveLimits(
      BudgetLimits(
        daily: rp(50000),
        categories: {'exp_food': rp(300000)},
        thresholds: const [80, 100],
      ),
    );
    await repo.saveAllocations(suggestedAllocations(rp(4000000)));
    final data = await repo.load();
    expect(data.limits.daily, rp(50000));
    expect(data.limits.weekly, 0);
    expect(data.limits.categories, {'exp_food': rp(300000)});
    expect(data.limits.thresholds, [80, 100]);
    expect(data.allocations.length, 5);
  });

  test('setor, tarik, dan hapus memengaruhi progres tujuan', () async {
    await repo.saveGoal(
      SavingsGoal(
        id: 'g',
        name: 'Darurat',
        accountId: 'acc_emergency',
        target: rp(1000000),
        createdAt: now,
        updatedAt: now,
      ),
      initial: rp(100000),
    );
    Future<int> saved() async {
      final data = await repo.load();
      return goalEntries(
        'g',
        data.contributions,
        data.transactions,
      ).fold<int>(0, (sum, e) => sum + e.amount);
    }

    await repo.contribute(
      txn('s', TxType.transfer, 200000, from: 'acc_bri', to: 'acc_emergency'),
      goalId: 'g',
      withdraw: false,
    );
    expect(await saved(), rp(300000));
    expect((await ledger()).totals().expense, 0);

    await expectLater(
      repo.contribute(
        txn('w', TxType.transfer, 400000, from: 'acc_emergency', to: 'acc_bri'),
        goalId: 'g',
        withdraw: true,
      ),
      throwsA(isA<ValidationException>()),
    );

    await repo.setDeleted('s', deleted: true);
    expect(await saved(), rp(100000));
  });

  test('transaksi tidak bisa dihapus permanen', () async {
    await repo.saveTransaction(
      txn('i', TxType.income, 50000, to: 'acc_cash', cat: 'inc_salary'),
    );
    await expectLater(repo.db.delete('transactions'), throwsA(anything));
  });
}
