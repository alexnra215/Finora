import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import '../widgets/common.dart';
import 'history.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final active = state.data.accounts.where((a) => !a.archived).toList();
    final archived = state.data.accounts.where((a) => a.archived).toList();

    Widget tile(Account a) => ListTile(
      leading: Icon(accountIcon(a.type)),
      title: Text(a.name),
      subtitle: Text(a.type.label),
      trailing: Text(
        money(context, state.ledger.balance(a.id)),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => AccountDetail(accountId: a.id)),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rekening'),
        actions: [
          IconButton(
            tooltip: 'Tambah rekening',
            icon: const Icon(Icons.add),
            onPressed: () => openAccountForm(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(child: Column(children: [for (final a in active) tile(a)])),
          if (archived.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: ExpansionTile(
                title: Text('Diarsipkan (${archived.length})'),
                children: [for (final a in archived) tile(a)],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AccountDetail extends StatelessWidget {
  const AccountDetail({super.key, required this.accountId});

  final String accountId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final account = state.ledger.accounts[accountId]!;
    final history = searchHistory(
      state.ledger,
      HistoryFilter(accountId: accountId),
      TxSort.newest,
    );
    var moneyIn = 0, moneyOut = 0;
    for (final t in history.where((t) => t.countsToBalance)) {
      if (t.destinationAccountId == accountId) moneyIn += t.amount;
      if (t.sourceAccountId == accountId) moneyOut += t.amount;
    }

    Widget line(String label, int value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(money(context, value)),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(account.name),
        actions: [
          IconButton(
            tooltip: 'Ubah rekening',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => openAccountForm(context, existing: account),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            title: 'Rekonsiliasi saldo',
            child: Column(
              children: [
                line('Saldo awal', account.openingBalance),
                line('Total masuk (termasuk transfer)', moneyIn),
                line('Total keluar (termasuk transfer)', moneyOut),
                const Divider(),
                line('Saldo saat ini', state.ledger.balance(accountId)),
                if (account.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(account.description),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            icon: const Icon(Icons.history),
            label: Text('Lihat riwayat (${history.length} transaksi)'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => HistoryScreen(accountId: accountId),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> openAccountForm(BuildContext context, {Account? existing}) {
  return Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => _AccountForm(existing)),
  );
}

class _AccountForm extends StatefulWidget {
  const _AccountForm(this.existing);

  final Account? existing;

  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _opening = TextEditingController(
    text: amountText(widget.existing?.openingBalance ?? 0),
  );
  late final _description = TextEditingController(
    text: widget.existing?.description,
  );
  late AccountType _type = widget.existing?.type ?? AccountType.bank;
  late bool _archived = widget.existing?.archived ?? false;

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.of(context);
    final old = widget.existing;
    final now = DateTime.now().toUtc().toIso8601String();
    try {
      await state.run(
        (repo) => repo.saveAccount(
          Account(
            id: old?.id ?? newId(),
            name: _name.text.trim(),
            type: _type,
            openingBalance: Money.parse(_opening.text) ?? 0,
            description: _description.text.trim(),
            archived: _archived,
            sortOrder: old?.sortOrder ?? state.data.accounts.length,
            createdAt: old?.createdAt ?? now,
            updatedAt: now,
          ),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? 'Tambah rekening' : 'Ubah rekening',
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nama rekening'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Wajib diisi' : null,
            ),
            gap,
            DropdownButtonFormField<AccountType>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Jenis'),
              items: [
                for (final t in AccountType.values)
                  DropdownMenuItem(value: t, child: Text(t.label)),
              ],
              onChanged: (v) => _type = v!,
            ),
            gap,
            AmountField(controller: _opening, label: 'Saldo awal'),
            gap,
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(labelText: 'Deskripsi'),
            ),
            if (widget.existing != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Arsipkan'),
                subtitle: const Text(
                  'Disembunyikan dari form; riwayat dan saldo tetap dihitung',
                ),
                value: _archived,
                onChanged: (v) => setState(() => _archived = v),
              ),
            gap,
            FilledButton(onPressed: _save, child: const Text('Simpan')),
          ],
        ),
      ),
    );
  }
}
