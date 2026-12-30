import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import '../widgets/common.dart';
import 'profile_form.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _form = GlobalKey<FormState>();
  final _profile = ProfileFields();
  final _balances = {
    for (final a in defaultAccounts) a.id: TextEditingController(),
  };
  final _selected = {for (final a in defaultAccounts) a.id};
  bool _saving = false;

  @override
  void dispose() {
    _profile.dispose();
    for (final c in _balances.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _start() async {
    if (_saving) return;
    if (!_form.currentState!.validate()) {
      showError(context, 'Periksa kembali isian yang ditandai.');
      return;
    }
    if (_selected.isEmpty) {
      showError(context, 'Pilih minimal satu rekening.');
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now().toUtc().toIso8601String();
    final profile = _profile.build(Profile(createdAt: now, updatedAt: now));
    try {
      await AppScope.of(context).run(
        (repo) => repo.completeOnboarding(
          profile: profile,
          accounts: [
            for (final (i, a) in defaultAccounts.indexed)
              if (_selected.contains(a.id))
                Account(
                  id: a.id,
                  name: a.name,
                  type: a.type,
                  openingBalance: Money.parse(_balances[a.id]!.text) ?? 0,
                  sortOrder: i,
                  createdAt: now,
                  updatedAt: now,
                ),
          ],
          allocations: suggestedAllocations(profile.monthlyIncome),
        ),
      );
    } catch (e) {
      if (mounted) {
        showError(context, e);
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _form,
          // Bukan ListView agar semua kolom ikut divalidasi.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Image.asset('assets/logo.png', height: 72),
                const SizedBox(height: 8),
                Text(
                  'FINORA',
                  textAlign: TextAlign.center,
                  style: text.headlineMedium?.copyWith(letterSpacing: 4),
                ),
                const Text(
                  'Your Money. Your Future.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Text('Profil Anda', style: text.titleLarge),
                const SizedBox(height: 12),
                ProfileFieldsView(_profile),
                const SizedBox(height: 24),
                Text('Rekening dan saldo saat ini', style: text.titleLarge),
                const Text(
                  'Hapus centang rekening yang tidak Anda pakai. Saldo '
                  'boleh dikosongkan dan diubah nanti.',
                ),
                const SizedBox(height: 8),
                for (final a in defaultAccounts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _selected.contains(a.id),
                          onChanged: (v) => setState(() {
                            v! ? _selected.add(a.id) : _selected.remove(a.id);
                          }),
                        ),
                        Expanded(
                          child: AmountField(
                            controller: _balances[a.id]!,
                            label: a.name,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                const Text(
                  'Anggaran awal memakai saran 60/15/10/10/5 dari '
                  'pendapatan bulanan. Anda bisa mengubahnya di menu Profil.',
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : _start,
                  child: const Text('Mulai'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
