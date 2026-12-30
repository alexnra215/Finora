import 'dart:convert';

import 'package:finora_core/finora_core.dart';
import 'package:sqflite/sqflite.dart';

class DataSnapshot {
  const DataSnapshot({
    this.profile,
    this.accounts = const [],
    this.categories = const [],
    this.transactions = const [],
    this.deleted = const [],
    this.allocations = const [],
    this.limits = const BudgetLimits(),
    this.goals = const [],
    this.contributions = const [],
  });

  final Profile? profile;
  final List<Account> accounts;
  final List<Category> categories;
  final List<Txn> transactions;
  final List<Txn> deleted;
  final List<Allocation> allocations;
  final BudgetLimits limits;
  final List<SavingsGoal> goals;
  final List<Contribution> contributions;
}

const _limitBudgets = ['daily', 'weekly', 'category'];
const _thresholdKey = 'budget_thresholds';

class ValidationException implements Exception {
  const ValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class Revision {
  const Revision(this.action, this.at, this.before, this.after);

  final String action;
  final DateTime at;
  final Map<String, Object?>? before;
  final Map<String, Object?>? after;
}

class FinoraRepository {
  FinoraRepository(this.db);

  final Database db;

  String _now() => DateTime.now().toUtc().toIso8601String();

  Future<DataSnapshot> load() async {
    final users = await db.query('users');
    final accounts = await db.query('accounts', orderBy: 'sort_order, name');
    final categories = await db.query(
      'transaction_categories',
      orderBy: 'kind, sort_order, name',
    );
    final all = [
      for (final row in await db.query('transactions')) Txn.fromMap(row),
    ];
    final allocations = await db.query(
      'budget_categories',
      where: 'budget_id = ?',
      whereArgs: ['monthly'],
      orderBy: 'sort_order',
    );
    final limitRows = await db.query(
      'budget_categories',
      where: 'budget_id IN (?, ?, ?)',
      whereArgs: _limitBudgets,
    );
    var daily = 0, weekly = 0;
    final categoryLimits = <String, int>{};
    for (final row in limitRows) {
      final amount = row['amount'] as int;
      switch (row['budget_id']) {
        case 'daily':
          daily = amount;
        case 'weekly':
          weekly = amount;
        default:
          categoryLimits[row['category_id'] as String] = amount;
      }
    }
    final setting = await db.query(
      'notification_settings',
      where: 'key = ?',
      whereArgs: [_thresholdKey],
    );
    final thresholds = setting.isEmpty
        ? null
        : BudgetLimits.parseThresholds(setting.first['value'] as String);
    final goals = await db.query('savings_goals', orderBy: 'created_at');
    final contributions = await db.query('savings_contributions');
    return DataSnapshot(
      limits: BudgetLimits(
        daily: daily,
        weekly: weekly,
        categories: categoryLimits,
        thresholds: thresholds ?? BudgetLimits.defaultThresholds,
      ),
      goals: [for (final row in goals) SavingsGoal.fromMap(row)],
      contributions: [
        for (final row in contributions) Contribution.fromMap(row),
      ],
      profile: users.isEmpty ? null : Profile.fromMap(users.first),
      accounts: [for (final row in accounts) Account.fromMap(row)],
      categories: [for (final row in categories) Category.fromMap(row)],
      transactions: all.where((t) => !t.isDeleted).toList(),
      deleted: all.where((t) => t.isDeleted).toList()
        ..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!)),
      allocations: [
        for (final row in allocations)
          Allocation(
            Bucket.values.byName(row['bucket'] as String),
            row['amount'] as int,
          ),
      ],
    );
  }

  Future<void> completeOnboarding({
    required Profile profile,
    required List<Account> accounts,
    required List<Allocation> allocations,
  }) {
    return db.transaction((tx) async {
      await _upsert(tx, 'users', profile.toMap());
      for (final account in accounts) {
        await _upsert(tx, 'accounts', account.toMap());
        await _audit(
          tx,
          'account',
          account.id,
          'create',
          null,
          account.toMap(),
        );
      }
      await _writeAllocations(tx, allocations);
    });
  }

  Future<void> saveProfile(Profile profile) =>
      _upsert(db, 'users', profile.copyWith(updatedAt: _now()).toMap());

  Future<void> saveAllocations(List<Allocation> allocations) =>
      db.transaction((tx) => _writeAllocations(tx, allocations));

  Future<void> saveLimits(BudgetLimits limits) {
    return db.transaction((tx) async {
      final now = _now();
      for (final id in _limitBudgets) {
        final old = await _find(tx, 'budgets', id);
        await _upsert(tx, 'budgets', {
          'id': id,
          'period': id == 'category' ? 'monthly' : id,
          'created_at': old?['created_at'] ?? now,
          'updated_at': now,
        });
        await tx.delete(
          'budget_categories',
          where: 'budget_id = ?',
          whereArgs: [id],
        );
      }
      Future<void> add(
        String budget,
        String id,
        int amount,
        String? category,
      ) async {
        if (amount <= 0) return;
        await tx.insert('budget_categories', {
          'id': id,
          'budget_id': budget,
          'category_id': category,
          'amount': amount,
        });
      }

      await add('daily', 'daily_total', limits.daily, null);
      await add('weekly', 'weekly_total', limits.weekly, null);
      for (final e in limits.categories.entries) {
        await add('category', 'category_${e.key}', e.value, e.key);
      }
      final setting = {
        'key': _thresholdKey,
        'value': limits.thresholds.join(','),
      };
      final changed = await tx.update(
        'notification_settings',
        setting,
        where: 'key = ?',
        whereArgs: [_thresholdKey],
      );
      if (changed == 0) await tx.insert('notification_settings', setting);
    });
  }

  /// Menyimpan tujuan tabungan. [initial] adalah uang yang sudah terkumpul
  /// sebelum dicatat di FINORA.
  Future<void> saveGoal(SavingsGoal goal, {int initial = 0}) {
    if (goal.name.trim().isEmpty || goal.target <= 0 || initial < 0) {
      throw const ValidationException('Isi nama dan target yang valid.');
    }
    return db.transaction((tx) async {
      final old = await _find(tx, 'savings_goals', goal.id);
      await _upsert(tx, 'savings_goals', goal.toMap());
      final initialId = 'init_${goal.id}';
      if (initial == 0) {
        await tx.delete(
          'savings_contributions',
          where: 'id = ?',
          whereArgs: [initialId],
        );
      } else {
        await _upsert(
          tx,
          'savings_contributions',
          Contribution(
            id: initialId,
            goalId: goal.id,
            amount: initial,
            date: Dates.ymd(DateTime.parse(goal.createdAt).toLocal()),
            createdAt: goal.createdAt,
          ).toMap(),
        );
      }
      await _audit(
        tx,
        'goal',
        goal.id,
        old == null ? 'create' : 'update',
        old,
        goal.toMap(),
      );
    });
  }

  /// Setor ke (atau tarik dari) tujuan tabungan lewat transfer.
  Future<void> contribute(
    Txn transfer, {
    required String goalId,
    required bool withdraw,
  }) {
    return db.transaction((tx) async {
      final accounts = {
        for (final row in await tx.query('accounts'))
          row['id'] as String: Account.fromMap(row),
      };
      final errors = validateTxn(transfer, accounts, const {});
      if (transfer.type != TxType.transfer) {
        errors.add('Setoran harus berupa transfer.');
      }
      final row = await _find(tx, 'savings_goals', goalId);
      if (row == null) {
        errors.add('Tujuan tabungan tidak ditemukan.');
      } else {
        final goalAccount = row['account_id'];
        final matches = withdraw
            ? transfer.sourceAccountId == goalAccount
            : transfer.destinationAccountId == goalAccount;
        if (!matches) errors.add('Rekening tidak sesuai dengan tujuan.');
        if (withdraw) {
          final entries = goalEntries(
            goalId,
            [
              for (final c in await tx.query(
                'savings_contributions',
                where: 'goal_id = ?',
                whereArgs: [goalId],
              ))
                Contribution.fromMap(c),
            ],
            [for (final t in await tx.query('transactions')) Txn.fromMap(t)],
          );
          final saved = entries.fold<int>(0, (sum, e) => sum + e.amount);
          if (transfer.amount > saved) {
            errors.add('Penarikan melebihi dana yang terkumpul.');
          }
        }
      }
      if (errors.isNotEmpty) throw ValidationException(errors.join('\n'));

      await _writeTxn(tx, transfer, null, null);
      await tx.insert(
        'savings_contributions',
        Contribution(
          id: newId(),
          goalId: goalId,
          transactionId: transfer.id,
          amount: withdraw ? -transfer.amount : transfer.amount,
          date: transfer.date,
          createdAt: _now(),
        ).toMap(),
      );
    });
  }

  Future<void> saveAccount(Account account) {
    if (account.name.trim().isEmpty) {
      throw const ValidationException('Nama rekening wajib diisi.');
    }
    return db.transaction((tx) async {
      final old = await _find(tx, 'accounts', account.id);
      await _upsert(tx, 'accounts', account.toMap());
      await _audit(
        tx,
        'account',
        account.id,
        old == null ? 'create' : 'update',
        old,
        account.toMap(),
      );
    });
  }

  Future<void> saveCategory(Category category) {
    if (category.name.trim().isEmpty) {
      throw const ValidationException('Nama kategori wajib diisi.');
    }
    return _upsert(db, 'transaction_categories', category.toMap());
  }

  /// Menyimpan transaksi baru atau perubahan. [fee] hanya untuk transfer dan
  /// dicatat sebagai pengeluaran "Biaya Admin" yang terhubung.
  Future<void> saveTransaction(Txn input, {int fee = 0}) {
    return db.transaction((tx) async {
      final accounts = {
        for (final row in await tx.query('accounts'))
          row['id'] as String: Account.fromMap(row),
      };
      final categories = {
        for (final row in await tx.query('transaction_categories'))
          row['id'] as String: Category.fromMap(row),
      };
      final errors = validateTxn(input, accounts, categories);
      if (fee < 0 || (fee > 0 && input.type != TxType.transfer)) {
        errors.add('Biaya admin tidak valid.');
      }
      if (errors.isNotEmpty) throw ValidationException(errors.join('\n'));

      final old = await _find(tx, 'transactions', input.id);
      var groupId = old?['group_id'] as String?;
      Map<String, Object?>? oldFee;
      if (input.type == TxType.transfer && groupId != null) {
        final rows = await tx.query(
          'transactions',
          where: "group_id = ? AND type = 'expense'",
          whereArgs: [groupId],
        );
        if (rows.isNotEmpty) oldFee = rows.first;
      }
      if (fee > 0) groupId ??= newId();

      await _writeTxn(tx, input, old, groupId);

      if (fee > 0) {
        final feeTxn = Txn(
          id: oldFee?['id'] as String? ?? newId(),
          type: TxType.expense,
          status: input.status,
          amount: fee,
          date: input.date,
          time: input.time,
          categoryId: feeCategoryId,
          sourceAccountId: input.sourceAccountId,
          description: 'Biaya admin transfer',
          createdAt: _now(),
          updatedAt: _now(),
        );
        await _writeTxn(tx, feeTxn, oldFee, groupId);
      } else if (oldFee != null && oldFee['deleted_at'] == null) {
        await _markDeleted(tx, oldFee, _now());
      }
    });
  }

  /// Hapus lunak / pulihkan. Menghapus transfer ikut menghapus biaya adminnya.
  Future<void> setDeleted(String id, {required bool deleted}) {
    return db.transaction((tx) async {
      final target = await _find(tx, 'transactions', id);
      if (target == null) {
        throw const ValidationException('Transaksi tidak ditemukan.');
      }
      final groupId = target['group_id'] as String?;
      var rows = [target];
      if (groupId != null && (!deleted || target['type'] == 'transfer')) {
        rows = await tx.query(
          'transactions',
          where: 'group_id = ?',
          whereArgs: [groupId],
        );
      }
      final stamp = _now();
      for (final row in rows) {
        if (deleted && row['deleted_at'] == null) {
          await _markDeleted(tx, row, stamp);
        } else if (!deleted && row['deleted_at'] == target['deleted_at']) {
          await _markDeleted(tx, row, null);
        }
      }
    });
  }

  Future<List<Revision>> revisions(String entityId) async {
    final rows = await db.query(
      'audit_logs',
      where: 'entity_id = ?',
      whereArgs: [entityId],
      orderBy: 'created_at DESC, rowid DESC',
    );
    Map<String, Object?>? decode(Object? json) => json == null
        ? null
        : jsonDecode(json as String) as Map<String, Object?>;
    return [
      for (final row in rows)
        Revision(
          row['action'] as String,
          DateTime.parse(row['created_at'] as String).toLocal(),
          decode(row['before_json']),
          decode(row['after_json']),
        ),
    ];
  }

  Future<void> _writeTxn(
    DatabaseExecutor tx,
    Txn input,
    Map<String, Object?>? old,
    String? groupId,
  ) async {
    final map = input.toMap()
      ..['group_id'] = groupId
      ..['revision'] = old == null ? 1 : (old['revision'] as int) + 1
      ..['created_at'] = old?['created_at'] ?? _now()
      ..['updated_at'] = _now()
      ..['deleted_at'] = null;
    await _upsert(tx, 'transactions', map);
    await _audit(
      tx,
      'transaction',
      input.id,
      old == null ? 'create' : 'update',
      old,
      map,
    );
  }

  Future<void> _markDeleted(
    DatabaseExecutor tx,
    Map<String, Object?> row,
    String? stamp,
  ) async {
    final map = {
      ...row,
      'deleted_at': stamp,
      'updated_at': _now(),
      'revision': (row['revision'] as int) + 1,
    };
    await _upsert(tx, 'transactions', map);
    await _audit(
      tx,
      'transaction',
      row['id'] as String,
      stamp == null ? 'restore' : 'delete',
      row,
      map,
    );
  }

  Future<void> _writeAllocations(
    DatabaseExecutor tx,
    List<Allocation> allocations,
  ) async {
    final now = _now();
    final existing = await _find(tx, 'budgets', 'monthly');
    await _upsert(tx, 'budgets', {
      'id': 'monthly',
      'period': 'monthly',
      'created_at': existing?['created_at'] ?? now,
      'updated_at': now,
    });
    await tx.delete(
      'budget_categories',
      where: 'budget_id = ?',
      whereArgs: ['monthly'],
    );
    for (final a in allocations) {
      await tx.insert('budget_categories', {
        'id': 'monthly_${a.bucket.name}',
        'budget_id': 'monthly',
        'bucket': a.bucket.name,
        'amount': a.amount,
        'sort_order': a.bucket.index,
      });
    }
  }

  Future<Map<String, Object?>?> _find(
    DatabaseExecutor tx,
    String table,
    String id,
  ) async {
    final rows = await tx.query(table, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : rows.first;
  }

  // Sengaja bukan INSERT OR REPLACE: REPLACE menghapus baris lama.
  Future<void> _upsert(
    DatabaseExecutor tx,
    String table,
    Map<String, Object?> map,
  ) async {
    final changed = await tx.update(
      table,
      map,
      where: 'id = ?',
      whereArgs: [map['id']],
    );
    if (changed == 0) await tx.insert(table, map);
  }

  Future<void> _audit(
    DatabaseExecutor tx,
    String type,
    String id,
    String action,
    Map<String, Object?>? before,
    Map<String, Object?>? after,
  ) {
    return tx.insert('audit_logs', {
      'id': newId(),
      'entity_type': type,
      'entity_id': id,
      'action': action,
      'before_json': before == null ? null : jsonEncode(before),
      'after_json': after == null ? null : jsonEncode(after),
      'created_at': _now(),
    });
  }
}
