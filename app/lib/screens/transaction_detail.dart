import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../data/repository.dart';
import '../state.dart';
import '../widgets/common.dart';
import 'transaction_form.dart';

Future<void> openTransactionDetail(BuildContext context, String id) {
  return Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => TransactionDetail(id: id)),
  );
}

class TransactionDetail extends StatelessWidget {
  const TransactionDetail({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final data = state.data;
    final matches = [
      ...data.transactions,
      ...data.deleted,
    ].where((t) => t.id == id);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState('Transaksi tidak ditemukan.'),
      );
    }
    final t = matches.first;
    final ledger = state.ledger;
    final category = ledger.categories[t.categoryId];
    final parent = ledger.categories[category?.parentId];

    String local(String iso) {
      final d = DateTime.parse(iso).toLocal();
      return '${Dates.short(Dates.ymd(d))} ${Dates.hm(d)}';
    }

    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );

    Future<void> delete() async {
      final ok = await confirm(
        context,
        title: 'Hapus transaksi?',
        message: t.type == TxType.transfer && t.groupId != null
            ? 'Transfer beserta biaya adminnya akan dipindahkan ke "Transaksi '
                  'terhapus" dan bisa dipulihkan.'
            : 'Transaksi akan dipindahkan ke "Transaksi terhapus" dan bisa '
                  'dipulihkan.',
        action: 'Hapus',
      );
      if (!ok || !context.mounted) return;
      try {
        await state.run((repo) => repo.setDeleted(t.id, deleted: true));
        if (context.mounted) Navigator.pop(context);
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail transaksi'),
        actions: [
          if (!t.isDeleted) ...[
            IconButton(
              tooltip: 'Ubah',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  openTransactionForm(context, t.type, existing: t),
            ),
            IconButton(
              tooltip: 'Hapus',
              icon: const Icon(Icons.delete_outline),
              onPressed: delete,
            ),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            child: Column(
              children: [
                Text(
                  money(context, t.amount),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Text(t.type.label),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            child: Column(
              children: [
                row('Tanggal', Dates.long(t.date)),
                row('Jam', t.time),
                if (category != null)
                  row('Kategori', (parent ?? category).name),
                if (parent != null) row('Subkategori', category!.name),
                if (t.sourceAccountId != null)
                  row(
                    'Rekening sumber',
                    ledger.accounts[t.sourceAccountId]?.name ?? '-',
                  ),
                if (t.destinationAccountId != null)
                  row(
                    'Rekening tujuan',
                    ledger.accounts[t.destinationAccountId]?.name ?? '-',
                  ),
                row('Keterangan', t.description.isEmpty ? '-' : t.description),
                row('Catatan', t.notes.isEmpty ? '-' : t.notes),
                row('Status', t.status.label),
                row(
                  'Sumber data',
                  t.dataSource == 'manual' ? 'Input manual' : t.dataSource,
                ),
                row('Dibuat', local(t.createdAt)),
                row('Diubah', local(t.updatedAt)),
                row('ID transaksi', t.id),
              ],
            ),
          ),
          if (t.isDeleted) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.restore),
              label: const Text('Pulihkan transaksi'),
              onPressed: () async {
                try {
                  await state.run(
                    (repo) => repo.setDeleted(t.id, deleted: false),
                  );
                } catch (e) {
                  if (context.mounted) showError(context, e);
                }
              },
            ),
          ],
          const SizedBox(height: 12),
          SectionCard(
            title: 'Riwayat perubahan',
            child: FutureBuilder<List<Revision>>(
              key: ValueKey('${t.id}-${t.revision}'),
              future: state.repository.revisions(t.id),
              builder: (context, snapshot) => Column(
                children: [
                  for (final r in snapshot.data ?? const <Revision>[])
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(switch (r.action) {
                        'create' => 'Dibuat',
                        'delete' => 'Dihapus',
                        'restore' => 'Dipulihkan',
                        _ => 'Diubah',
                      }),
                      subtitle: Text(
                        [
                          '${Dates.short(Dates.ymd(r.at))} ${Dates.hm(r.at)}',
                          if (r.action == 'update')
                            ..._changes(context, ledger, r),
                        ].join('\n'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static List<String> _changes(
    BuildContext context,
    Ledger ledger,
    Revision r,
  ) {
    const fields = {
      'amount': 'Nominal',
      'occurred_date': 'Tanggal',
      'occurred_time': 'Jam',
      'category_id': 'Kategori',
      'source_account_id': 'Sumber',
      'destination_account_id': 'Tujuan',
      'description': 'Keterangan',
      'notes': 'Catatan',
      'status': 'Status',
    };
    String show(String field, Object? value) {
      if (value == null || value == '') return '-';
      if (field == 'amount') return money(context, value as int);
      if (field == 'category_id') {
        return ledger.categories[value]?.name ?? '$value';
      }
      if (field.endsWith('account_id')) {
        return ledger.accounts[value]?.name ?? '$value';
      }
      return '$value';
    }

    return [
      for (final e in fields.entries)
        if (r.before?[e.key] != r.after?[e.key])
          '${e.value}: ${show(e.key, r.before?[e.key])} → '
              '${show(e.key, r.after?[e.key])}',
    ];
  }
}
