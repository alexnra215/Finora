import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../widgets/common.dart';

/// Isian profil yang dipakai onboarding dan menu Profil.
class ProfileFields {
  ProfileFields([Profile? p])
    : name = TextEditingController(text: p?.name),
      income = TextEditingController(
        text: amountText(p?.monthlyIncome ?? Money.fromRupiah(3000000)),
      ),
      salaryDay = TextEditingController(text: '${p?.salaryDay ?? 1}'),
      goal = TextEditingController(text: p?.financialGoal),
      risk = p?.riskProfile ?? 'conservative';

  final TextEditingController name;
  final TextEditingController income;
  final TextEditingController salaryDay;
  final TextEditingController goal;
  String risk;

  Profile build(Profile base) => base.copyWith(
    name: name.text.trim(),
    monthlyIncome: Money.parse(income.text) ?? 0,
    salaryDay: int.parse(salaryDay.text),
    financialGoal: goal.text.trim(),
    riskProfile: risk,
  );

  void dispose() {
    name.dispose();
    income.dispose();
    salaryDay.dispose();
    goal.dispose();
  }
}

class ProfileFieldsView extends StatelessWidget {
  const ProfileFieldsView(this.fields, {super.key});

  final ProfileFields fields;

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    return Column(
      children: [
        TextFormField(
          controller: fields.name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Nama'),
        ),
        gap,
        AmountField(
          controller: fields.income,
          label: 'Pendapatan bulanan',
          required: true,
        ),
        gap,
        TextFormField(
          controller: fields.salaryDay,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Tanggal gajian (1–31)'),
          validator: (v) {
            final day = int.tryParse(v ?? '');
            return day == null || day < 1 || day > 31 ? 'Isi 1–31' : null;
          },
        ),
        gap,
        TextFormField(
          controller: fields.goal,
          decoration: const InputDecoration(labelText: 'Tujuan keuangan'),
        ),
        gap,
        DropdownButtonFormField<String>(
          initialValue: fields.risk,
          decoration: const InputDecoration(labelText: 'Profil risiko'),
          items: [
            for (final e in Profile.riskLabels.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) => fields.risk = v!,
        ),
      ],
    );
  }
}
