import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import '../widgets/common.dart';
import 'allocations.dart';
import 'categories.dart';
import 'profile_form.dart';
import 'transaction_detail.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final profile = state.data.profile!;

    Widget link(String title, IconData icon, Widget screen) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => screen),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                link(
                  'Profil keuangan',
                  Icons.person_outline,
                  const _ProfileEdit(),
                ),
                link(
                  'Alokasi anggaran',
                  Icons.pie_chart_outline,
                  const AllocationScreen(),
                ),
                link(
                  'Kategori',
                  Icons.category_outlined,
                  const CategoriesScreen(),
                ),
                link(
                  'Transaksi terhapus',
                  Icons.restore_from_trash_outlined,
                  const _DeletedScreen(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Tampilan',
            child: Column(
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'system', label: Text('Sistem')),
                    ButtonSegment(value: 'light', label: Text('Terang')),
                    ButtonSegment(value: 'dark', label: Text('Gelap')),
                  ],
                  selected: {profile.themeMode},
                  onSelectionChanged: (s) => state.run(
                    (repo) =>
                        repo.saveProfile(profile.copyWith(themeMode: s.first)),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sembunyikan saldo'),
                  value: profile.hideBalances,
                  onChanged: (v) => state.run(
                    (repo) =>
                        repo.saveProfile(profile.copyWith(hideBalances: v)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const SectionCard(
            title: 'Tentang FINORA',
            child: Text(
              'Versi 0.1.0 · Your Money. Your Future.\n\n'
              'Data hanya disimpan di perangkat ini. Ekspor dan cadangan belum '
              'tersedia, jadi jangan hapus aplikasi atau data aplikasinya.',
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileEdit extends StatefulWidget {
  const _ProfileEdit();

  @override
  State<_ProfileEdit> createState() => _ProfileEditState();
}

class _ProfileEditState extends State<_ProfileEdit> {
  final _form = GlobalKey<FormState>();
  ProfileFields? _fields;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fields ??= ProfileFields(AppScope.of(context).data.profile);
  }

  @override
  void dispose() {
    _fields?.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.of(context);
    try {
      await state.run(
        (repo) => repo.saveProfile(_fields!.build(state.data.profile!)),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil keuangan')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProfileFieldsView(_fields!),
              const SizedBox(height: 16),
              FilledButton(onPressed: _save, child: const Text('Simpan')),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeletedScreen extends StatelessWidget {
  const _DeletedScreen();

  @override
  Widget build(BuildContext context) {
    final List<Txn> deleted = AppScope.of(context).data.deleted;
    return Scaffold(
      appBar: AppBar(title: const Text('Transaksi terhapus')),
      body: deleted.isEmpty
          ? const Center(child: EmptyState('Tidak ada transaksi terhapus.'))
          : ListView.builder(
              itemCount: deleted.length,
              itemBuilder: (context, i) => TxnTile(
                deleted[i],
                showDate: true,
                onTap: () => openTransactionDetail(context, deleted[i].id),
              ),
            ),
    );
  }
}
