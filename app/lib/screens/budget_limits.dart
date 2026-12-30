import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import '../widgets/common.dart';

class BudgetLimitsScreen extends StatefulWidget {
  const BudgetLimitsScreen({super.key});

  @override
  State<BudgetLimitsScreen> createState() => _BudgetLimitsScreenState();
}

class _BudgetLimitsScreenState extends State<BudgetLimitsScreen> {
  final _form = GlobalKey<FormState>();
  final _daily = TextEditingController();
  final _weekly = TextEditingController();
  final _thresholds = TextEditingController();
  final _categories = <String, TextEditingController>{};
  List<Category> _list = const [];
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final data = AppScope.of(context).data;
    _daily.text = amountText(data.limits.daily);
    _weekly.text = amountText(data.limits.weekly);
    _thresholds.text = data.limits.thresholds.join(', ');
    _list = data.categories
        .where(
          (c) =>
              c.kind == TxType.expense &&
              (!c.archived || data.limits.categories.containsKey(c.id)),
        )
        .toList();
    for (final c in _list) {
      _categories[c.id] = TextEditingController(
        text: amountText(data.limits.categories[c.id] ?? 0),
      );
    }
  }

  @override
  void dispose() {
    for (final c in [_daily, _weekly, _thresholds, ..._categories.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    try {
      await AppScope.of(context).run(
        (repo) => repo.saveLimits(
          BudgetLimits(
            daily: Money.parse(_daily.text) ?? 0,
            weekly: Money.parse(_weekly.text) ?? 0,
            thresholds: BudgetLimits.parseThresholds(_thresholds.text)!,
            categories: {
              for (final e in _categories.entries)
                if ((Money.parse(e.value.text) ?? 0) > 0)
                  e.key: Money.parse(e.value.text)!,
            },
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
        title: const Text('Batas anggaran'),
        actions: [TextButton(onPressed: _save, child: const Text('Simpan'))],
      ),
      body: Form(
        key: _form,
        // Bukan ListView agar semua kolom ikut divalidasi.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Kosongkan bila tidak ingin dibatasi.'),
              gap,
              AmountField(controller: _daily, label: 'Batas belanja harian'),
              gap,
              AmountField(controller: _weekly, label: 'Batas belanja mingguan'),
              gap,
              TextFormField(
                controller: _thresholds,
                decoration: const InputDecoration(
                  labelText: 'Ambang peringatan (%)',
                  helperText: 'Pisahkan dengan koma, contoh: 50, 75, 90, 100',
                ),
                validator: (v) => BudgetLimits.parseThresholds(v ?? '') == null
                    ? 'Isi angka 1–100 dipisah koma'
                    : null,
              ),
              const SizedBox(height: 24),
              Text(
                'Per kategori (bulanan)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              gap,
              for (final c in _list) ...[
                AmountField(controller: _categories[c.id]!, label: c.name),
                gap,
              ],
              FilledButton(onPressed: _save, child: const Text('Simpan')),
            ],
          ),
        ),
      ),
    );
  }
}
