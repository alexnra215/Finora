import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import '../widgets/budget_alert.dart';
import '../widgets/common.dart';

Future<void> openTransactionForm(
  BuildContext context,
  TxType type, {
  Txn? existing,
}) {
  return Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => TransactionForm(type: type, existing: existing),
    ),
  );
}

class TransactionForm extends StatefulWidget {
  const TransactionForm({super.key, required this.type, this.existing});

  final TxType type;
  final Txn? existing;

  @override
  State<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<TransactionForm> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _fee = TextEditingController();
  final _description = TextEditingController();
  final _notes = TextEditingController();
  late TxType _type = widget.type;
  late String _date;
  late String _time;
  String? _source;
  String? _destination;
  String? _category;
  bool _pending = false;
  bool _saving = false;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final t = widget.existing;
    final now = DateTime.now();
    _date = t?.date ?? Dates.ymd(now);
    _time = t?.time ?? Dates.hm(now);
    if (t == null) return;
    _amount.text = amountText(t.amount);
    _description.text = t.description;
    _notes.text = t.notes;
    _source = t.sourceAccountId;
    _destination = t.destinationAccountId;
    _category = t.categoryId;
    _pending = t.status == TxStatus.pending;
    final fee = _linkedFee(t);
    if (fee != null) _fee.text = amountText(fee.amount);
  }

  Txn? _linkedFee(Txn t) {
    if (t.type != TxType.transfer || t.groupId == null) return null;
    for (final other in AppScope.of(context).data.transactions) {
      if (other.groupId == t.groupId && other.type == TxType.expense) {
        return other;
      }
    }
    return null;
  }

  @override
  void dispose() {
    _amount.dispose();
    _fee.dispose();
    _description.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final state = AppScope.of(context);
    final existing = widget.existing;
    final amount = Money.parse(_amount.text)!;
    final fee = _type == TxType.transfer ? Money.parse(_fee.text) ?? 0 : 0;
    final now = DateTime.now().toUtc().toIso8601String();
    final txn = Txn(
      id: existing?.id ?? newId(),
      type: _type,
      status: _pending ? TxStatus.pending : TxStatus.confirmed,
      amount: amount,
      date: _date,
      time: _time,
      categoryId: _type == TxType.transfer ? null : _category,
      sourceAccountId: _type == TxType.income ? null : _source,
      destinationAccountId: _type == TxType.expense ? null : _destination,
      description: _description.text.trim(),
      notes: _notes.text.trim(),
      dataSource: existing?.dataSource ?? 'manual',
      groupId: existing?.groupId,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    setState(() => _saving = true);
    try {
      // Peringatkan bila saldo sumber menjadi minus, tanpa memblokir.
      if (txn.sourceAccountId != null && !_pending) {
        var balance = state.ledger.balance(txn.sourceAccountId!);
        if (existing != null && existing.countsToBalance) {
          if (existing.sourceAccountId == txn.sourceAccountId) {
            balance += existing.amount + (_linkedFee(existing)?.amount ?? 0);
          }
          if (existing.destinationAccountId == txn.sourceAccountId) {
            balance -= existing.amount;
          }
        }
        if (balance - amount - fee < 0) {
          final proceed = await confirm(
            context,
            title: 'Saldo tidak cukup',
            message:
                'Saldo rekening sumber akan menjadi minus. Periksa saldo '
                'awal atau transaksi yang belum dicatat.',
            action: 'Tetap simpan',
          );
          if (!proceed) return;
        }
      }
      final before = currentBudgetWatches(state);
      await state.run((repo) => repo.saveTransaction(txn, fee: fee));
      if (mounted) await showBudgetAlert(context, before);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = AppScope.of(context).data;
    const gap = SizedBox(height: 12);

    Widget accountField(
      String label,
      String? value,
      ValueChanged<String?> onChanged,
    ) => DropdownButtonFormField<String>(
      key: ValueKey('$label-$_type'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final a in data.accounts)
          if (!a.archived || a.id == value)
            DropdownMenuItem(value: a.id, child: Text(a.name)),
      ],
      onChanged: onChanged,
      validator: (v) => v == null ? 'Wajib dipilih' : null,
    );

    String categoryName(Category c) {
      for (final parent in data.categories) {
        if (parent.id == c.parentId) return '${parent.name} › ${c.name}';
      }
      return c.name;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.existing == null ? 'Catat' : 'Ubah'} '
          '${_type.label.toLowerCase()}',
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.existing == null) ...[
              SegmentedButton<TxType>(
                segments: [
                  for (final t in TxType.values)
                    ButtonSegment(value: t, label: Text(t.label)),
                ],
                selected: {_type},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() {
                  _type = s.first;
                  _category = null;
                }),
              ),
              gap,
            ],
            AmountField(controller: _amount, label: 'Nominal', required: true),
            gap,
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(Dates.short(_date)),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.parse(_date),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setState(() => _date = Dates.ymd(picked));
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.schedule, size: 18),
                    label: Text(_time),
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: int.parse(_time.substring(0, 2)),
                          minute: int.parse(_time.substring(3)),
                        ),
                      );
                      if (picked != null) {
                        setState(
                          () => _time = Dates.hm(
                            DateTime(2000, 1, 1, picked.hour, picked.minute),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
            gap,
            if (_type != TxType.income) ...[
              accountField(
                _type == TxType.transfer ? 'Dari rekening' : 'Dibayar dari',
                _source,
                (v) => _source = v,
              ),
              gap,
            ],
            if (_type != TxType.expense) ...[
              accountField(
                _type == TxType.transfer ? 'Ke rekening' : 'Masuk ke',
                _destination,
                (v) => _destination = v,
              ),
              gap,
            ],
            if (_type == TxType.transfer) ...[
              AmountField(controller: _fee, label: 'Biaya admin (opsional)'),
              gap,
            ] else ...[
              DropdownButtonFormField<String>(
                key: ValueKey('category-$_type'),
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: [
                  for (final c in data.categories)
                    if (c.kind == _type && (!c.archived || c.id == _category))
                      DropdownMenuItem(
                        value: c.id,
                        child: Text(categoryName(c)),
                      ),
                ],
                onChanged: (v) => _category = v,
                validator: (v) => v == null ? 'Wajib dipilih' : null,
              ),
              gap,
            ],
            TextFormField(
              controller: _description,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Keterangan'),
            ),
            gap,
            TextFormField(
              controller: _notes,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Catatan tambahan'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tandai tertunda'),
              subtitle: const Text('Belum memengaruhi saldo'),
              value: _pending,
              onChanged: (v) => setState(() => _pending = v),
            ),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
