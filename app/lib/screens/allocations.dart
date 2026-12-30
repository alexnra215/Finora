import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import '../widgets/common.dart';

/// Nominal dan persentase saling mengikuti; nominal yang disimpan.
class AllocationScreen extends StatefulWidget {
  const AllocationScreen({super.key});

  @override
  State<AllocationScreen> createState() => _AllocationScreenState();
}

class _AllocationScreenState extends State<AllocationScreen> {
  final _form = GlobalKey<FormState>();
  final _amounts = {for (final b in Bucket.values) b: TextEditingController()};
  final _percents = {for (final b in Bucket.values) b: TextEditingController()};
  bool _loaded = false;
  int _income = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final data = AppScope.of(context).data;
    _income = data.profile!.monthlyIncome;
    _fill(data.allocations);
  }

  void _fill(List<Allocation> allocations) {
    for (final a in allocations) {
      _amounts[a.bucket]!.text = amountText(a.amount);
      _percents[a.bucket]!.text = '${Money.percent(a.amount, _income)}';
    }
  }

  @override
  void dispose() {
    for (final c in [..._amounts.values, ..._percents.values]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _total => _amounts.values.fold<int>(
    0,
    (sum, c) => sum + (Money.parse(c.text) ?? 0),
  );

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    try {
      await AppScope.of(context).run(
        (repo) => repo.saveAllocations([
          for (final b in Bucket.values)
            Allocation(b, Money.parse(_amounts[b]!.text) ?? 0),
        ]),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rest = _income - _total;
    return Scaffold(
      appBar: AppBar(title: const Text('Alokasi anggaran')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pendapatan bulanan: ${Money.format(_income)}'),
              const SizedBox(height: 12),
              for (final b in Bucket.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AmountField(
                          controller: _amounts[b]!,
                          label: b.label,
                          onChanged: (text) => setState(() {
                            _percents[b]!.text =
                                '${Money.percent(Money.parse(text) ?? 0, _income)}';
                          }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 90,
                        child: TextFormField(
                          controller: _percents[b],
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(suffixText: '%'),
                          onChanged: (text) {
                            final percent = int.tryParse(text);
                            if (percent == null ||
                                percent < 0 ||
                                percent > 100) {
                              return;
                            }
                            setState(
                              () => _amounts[b]!.text = amountText(
                                _income * percent ~/ 100,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              Text(
                rest >= 0
                    ? 'Belum dialokasikan: ${Money.format(rest)}'
                    : 'Alokasi melebihi pendapatan ${Money.format(-rest)}',
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () =>
                    setState(() => _fill(suggestedAllocations(_income))),
                child: const Text('Pakai saran 60/15/10/10/5'),
              ),
              FilledButton(onPressed: _save, child: const Text('Simpan')),
            ],
          ),
        ),
      ),
    );
  }
}
