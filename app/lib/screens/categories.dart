import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import '../widgets/common.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final categories = AppScope.of(context).data.categories;

    Widget tile(Category c, {bool child = false}) => ListTile(
      contentPadding: EdgeInsets.only(left: child ? 56 : 16, right: 16),
      leading: Icon(categoryIcons[c.icon] ?? Icons.category_outlined),
      title: Text(c.name),
      subtitle: c.archived ? const Text('Diarsipkan') : null,
      onTap: () => _open(context, c.kind, c),
    );

    Widget list(TxType kind) => ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        for (final parent in categories)
          if (parent.kind == kind && parent.parentId == null) ...[
            tile(parent),
            for (final c in categories)
              if (c.parentId == parent.id) tile(c, child: true),
          ],
      ],
    );

    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Kategori'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Pengeluaran'),
                Tab(text: 'Pemasukan'),
              ],
            ),
          ),
          body: TabBarView(
            children: [list(TxType.expense), list(TxType.income)],
          ),
          floatingActionButton: FloatingActionButton(
            tooltip: 'Tambah kategori',
            onPressed: () => _open(
              context,
              DefaultTabController.of(context).index == 0
                  ? TxType.expense
                  : TxType.income,
              null,
            ),
            child: const Icon(Icons.add),
          ),
        ),
      ),
    );
  }

  static void _open(BuildContext context, TxType kind, Category? existing) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => _CategoryForm(kind, existing)),
    );
  }
}

class _CategoryForm extends StatefulWidget {
  const _CategoryForm(this.kind, this.existing);

  final TxType kind;
  final Category? existing;

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late String _icon = widget.existing?.icon ?? 'other';
  late String? _parent = widget.existing?.parentId;
  late Bucket? _bucket = widget.existing?.bucket;
  late bool _archived = widget.existing?.archived ?? false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.of(context);
    try {
      await state.run(
        (repo) => repo.saveCategory(
          Category(
            id: widget.existing?.id ?? newId(),
            parentId: _parent,
            kind: widget.kind,
            name: _name.text.trim(),
            icon: _icon,
            bucket: widget.kind == TxType.expense ? _bucket : null,
            archived: _archived,
            sortOrder: widget.existing?.sortOrder ?? 100,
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
    final categories = AppScope.of(context).data.categories;
    final hasChildren =
        widget.existing != null &&
        categories.any((c) => c.parentId == widget.existing!.id);
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? 'Tambah kategori' : 'Ubah kategori',
        ),
      ),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nama kategori'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Wajib diisi' : null,
              ),
              gap,
              Wrap(
                spacing: 4,
                children: [
                  for (final e in categoryIcons.entries)
                    IconButton(
                      tooltip: e.key,
                      isSelected: _icon == e.key,
                      style: IconButton.styleFrom(
                        backgroundColor: _icon == e.key
                            ? Theme.of(context).colorScheme.secondaryContainer
                            : null,
                      ),
                      onPressed: () => setState(() => _icon = e.key),
                      icon: Icon(e.value),
                    ),
                ],
              ),
              gap,
              // Hanya satu tingkat subkategori.
              if (!hasChildren)
                DropdownButtonFormField<String?>(
                  initialValue: _parent,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Subkategori dari',
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Tidak ada (kategori utama)'),
                    ),
                    for (final c in categories)
                      if (c.kind == widget.kind &&
                          c.parentId == null &&
                          c.id != widget.existing?.id)
                        DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => _parent = v,
                ),
              if (widget.kind == TxType.expense) ...[
                gap,
                DropdownButtonFormField<Bucket?>(
                  initialValue: _bucket,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Pos anggaran'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Ikuti induk / kebutuhan hidup'),
                    ),
                    for (final b in Bucket.values)
                      if (b.isConsumption)
                        DropdownMenuItem(value: b, child: Text(b.label)),
                  ],
                  onChanged: (v) => _bucket = v,
                ),
              ],
              if (widget.existing != null &&
                  widget.existing!.id != feeCategoryId)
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
