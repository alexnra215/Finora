// Mencetak skema dan contoh baris (hasil toMap) untuk verify_schema.py.
import 'dart:convert';

import 'package:finora_core/finora_core.dart';

void main() {
  const now = '2026-12-29T00:00:00Z';
  print(
    jsonEncode({
      'statements': migrations[schemaVersion],
      'users': [const Profile(createdAt: now, updatedAt: now).toMap()],
      'accounts': [
        for (final a in defaultAccounts)
          Account(
            id: a.id,
            name: a.name,
            type: a.type,
            createdAt: now,
            updatedAt: now,
          ).toMap(),
      ],
      'transaction_categories': [for (final c in defaultCategories) c.toMap()],
      'transactions': [
        const Txn(
          id: 't1',
          type: TxType.expense,
          amount: 1500000,
          date: '2026-12-29',
          time: '10:00',
          categoryId: 'exp_food',
          sourceAccountId: 'acc_cash',
          createdAt: now,
          updatedAt: now,
        ).toMap(),
      ],
    }),
  );
}
