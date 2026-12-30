import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'transaction_detail.dart';

GoalProgress _progress(AppState state, SavingsGoal goal) => GoalProgress(
  goal,
  goalEntries(goal.id, state.data.contributions, state.data.transactions),
  Dates.ymd(DateTime.now()),
);

/// Rekening yang boleh menampung tujuan tabungan.
bool _canHold(Account a) =>
    AccountType.saving.contains(a.type) || a.type == AccountType.investment;

void _push(BuildContext context, Widget screen) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

class GoalList extends StatelessWidget {
  const GoalList({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final goals = [...state.data.goals]
      ..sort((a, b) => (a.archived ? 1 : 0).compareTo(b.archived ? 1 : 0));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (goals.isEmpty)
          const EmptyState(
            'Belum ada tujuan tabungan. Contoh: Dana Darurat, Kendaraan, '
            'Pendidikan.',
            icon: Icons.savings_outlined,
          ),
        for (final goal in goals) ...[
          Builder(
            builder: (context) {
              final p = _progress(state, goal);
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _push(context, GoalDetail(goalId: goal.id)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: HorizontalBars([
                      BarItem(
                        goal.archived ? '${goal.name} (arsip)' : goal.name,
                        p.saved,
                        max: goal.target,
                        note: p.remaining == 0
                            ? 'Target tercapai'
                            : '${p.percent}% · kurang '
                                  '${money(context, p.remaining)}',
                      ),
                    ], overIsBad: false),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
        ],
        FilledButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Tambah tujuan'),
          onPressed: () => _push(context, const _GoalForm(null)),
        ),
      ],
    );
  }
}

class GoalDetail extends StatelessWidget {
  const GoalDetail({super.key, required this.goalId});

  final String goalId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final goal = state.data.goals.firstWhere((g) => g.id == goalId);
    final entries = goalEntries(
      goal.id,
      state.data.contributions,
      state.data.transactions,
    );
    final p = _progress(state, goal);
    final estimate = p.estimatedMonth;
    final suggested = p.suggestedMonthly;

    Widget line(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(goal.name),
        actions: [
          IconButton(
            tooltip: 'Ubah tujuan',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _push(context, _GoalForm(goal)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            child: Column(
              children: [
                HorizontalBars([
                  BarItem('${p.percent}%', p.saved, max: goal.target),
                ], overIsBad: false),
                line(
                  'Rekening',
                  state.ledger.accounts[goal.accountId]?.name ?? '-',
                ),
                line('Kurang', money(context, p.remaining)),
                if (goal.monthlyContribution > 0)
                  line(
                    'Setoran per bulan',
                    money(context, goal.monthlyContribution),
                  ),
                if (p.remaining > 0 && estimate != null)
                  line('Perkiraan tercapai', Dates.monthLabel(estimate)),
                if (goal.targetDate != null)
                  line('Tanggal target', Dates.short(goal.targetDate!)),
                if (suggested != null)
                  line('Perlu per bulan', money(context, suggested)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Setor'),
                  onPressed: () =>
                      _push(context, _ContributionForm(goal, withdraw: false)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.remove),
                  label: const Text('Tarik'),
                  onPressed: p.saved <= 0
                      ? null
                      : () => _push(
                          context,
                          _ContributionForm(goal, withdraw: true),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Riwayat tabungan',
            child: entries.isEmpty
                ? const EmptyState('Belum ada setoran.')
                : Column(
                    children: [
                      for (final e in entries)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            e.transaction == null
                                ? 'Sudah terkumpul sebelumnya'
                                : e.amount > 0
                                ? 'Setoran'
                                : 'Penarikan',
                          ),
                          subtitle: Text(Dates.short(e.date)),
                          trailing: Text(money(context, e.amount)),
                          onTap: e.transaction == null
                              ? null
                              : () => openTransactionDetail(
                                  context,
                                  e.transaction!.id,
                                ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _GoalForm extends StatefulWidget {
  const _GoalForm(this.existing);

  final SavingsGoal? existing;

  @override
  State<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<_GoalForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _target = TextEditingController(
    text: amountText(widget.existing?.target ?? 0),
  );
  late final _monthly = TextEditingController(
    text: amountText(widget.existing?.monthlyContribution ?? 0),
  );
  final _initial = TextEditingController();
  late String? _account = widget.existing?.accountId;
  late String? _date = widget.existing?.targetDate;
  late bool _archived = widget.existing?.archived ?? false;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final id = widget.existing?.id;
    if (id == null) return;
    for (final c in AppScope.of(context).data.contributions) {
      if (c.goalId == id && c.transactionId == null) {
        _initial.text = amountText(c.amount);
      }
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _target, _monthly, _initial]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.of(context);
    final old = widget.existing;
    final now = DateTime.now().toUtc().toIso8601String();
    try {
      await state.run(
        (repo) => repo.saveGoal(
          SavingsGoal(
            id: old?.id ?? newId(),
            name: _name.text.trim(),
            accountId: _account!,
            target: Money.parse(_target.text)!,
            targetDate: _date,
            monthlyContribution: Money.parse(_monthly.text) ?? 0,
            archived: _archived,
            createdAt: old?.createdAt ?? now,
            updatedAt: now,
          ),
          initial: Money.parse(_initial.text) ?? 0,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = AppScope.of(context).data.accounts
        .where((a) => _canHold(a) && (!a.archived || a.id == _account))
        .toList();
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Tambah tujuan' : 'Ubah tujuan'),
      ),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (accounts.isEmpty) ...[
                const Text(
                  'Tambahkan dulu rekening berjenis Tabungan, Dana '
                  'darurat, atau Investasi di menu Rekening.',
                ),
                gap,
              ],
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama tujuan'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Wajib diisi' : null,
              ),
              gap,
              AmountField(controller: _target, label: 'Target', required: true),
              gap,
              DropdownButtonFormField<String>(
                initialValue: _account,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Disimpan di rekening',
                ),
                items: [
                  for (final a in accounts)
                    DropdownMenuItem(value: a.id, child: Text(a.name)),
                ],
                onChanged: (v) => _account = v,
                validator: (v) => v == null ? 'Wajib dipilih' : null,
              ),
              gap,
              AmountField(
                controller: _monthly,
                label: 'Rencana setoran per bulan',
              ),
              gap,
              AmountField(
                controller: _initial,
                label: 'Sudah terkumpul sebelumnya',
              ),
              gap,
              OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text(
                  _date == null
                      ? 'Tanggal target (opsional)'
                      : 'Target ${Dates.short(_date!)}',
                ),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date == null
                        ? DateTime.now()
                        : DateTime.parse(_date!),
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    setState(() => _date = Dates.ymd(picked));
                  }
                },
              ),
              if (widget.existing != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Arsipkan'),
                  value: _archived,
                  onChanged: (v) => setState(() => _archived = v),
                ),
              gap,
              FilledButton(onPressed: _save, child: const Text('Simpan')),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContributionForm extends StatefulWidget {
  const _ContributionForm(this.goal, {required this.withdraw});

  final SavingsGoal goal;
  final bool withdraw;

  @override
  State<_ContributionForm> createState() => _ContributionFormState();
}

class _ContributionFormState extends State<_ContributionForm> {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: widget.withdraw ? '' : amountText(widget.goal.monthlyContribution),
  );
  String? _other;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final state = AppScope.of(context);
    final now = DateTime.now();
    final stamp = now.toUtc().toIso8601String();
    final txn = Txn(
      id: newId(),
      type: TxType.transfer,
      amount: Money.parse(_amount.text)!,
      date: Dates.ymd(now),
      time: Dates.hm(now),
      sourceAccountId: widget.withdraw ? widget.goal.accountId : _other,
      destinationAccountId: widget.withdraw ? _other : widget.goal.accountId,
      description: '${widget.withdraw ? 'Tarik' : 'Setor'} ${widget.goal.name}',
      createdAt: stamp,
      updatedAt: stamp,
    );
    try {
      await state.run(
        (repo) => repo.contribute(
          txn,
          goalId: widget.goal.id,
          withdraw: widget.withdraw,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        showError(context, e);
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.withdraw ? 'Tarik dari' : 'Setor ke'} '
          '${widget.goal.name}',
        ),
      ),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AmountField(
                controller: _amount,
                label: 'Nominal',
                required: true,
              ),
              gap,
              DropdownButtonFormField<String>(
                initialValue: _other,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: widget.withdraw ? 'Ke rekening' : 'Dari rekening',
                ),
                items: [
                  for (final a in state.data.accounts)
                    if (!a.archived && a.id != widget.goal.accountId)
                      DropdownMenuItem(
                        value: a.id,
                        child: Text(
                          '${a.name} · '
                          '${money(context, state.ledger.balance(a.id))}',
                        ),
                      ),
                ],
                onChanged: (v) => _other = v,
                validator: (v) => v == null ? 'Wajib dipilih' : null,
              ),
              gap,
              const Text('Dicatat sebagai transfer, bukan pengeluaran.'),
              gap,
              FilledButton(
                onPressed: _saving ? null : _save,
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
