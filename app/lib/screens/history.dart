import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import '../widgets/common.dart';
import 'transaction_detail.dart';

/// Buku besar transaksi: pencarian, filter, urutan, dan ringkasan periode.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, this.accountId});

  /// Bila diisi, hanya menampilkan riwayat rekening ini.
  final String? accountId;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _search = TextEditingController();
  TxType? _type;
  String? _categoryId;
  late String? _accountId = widget.accountId;
  DateRange _range = const DateRange();
  TxSort _sort = TxSort.newest;
  GroupPeriod _period = GroupPeriod.day;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _hasSheetFilter =>
      _range.from != null || _categoryId != null || _accountId != null;

  Future<void> _openFilters() async {
    final data = AppScope.of(context).data;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) {
          void update(VoidCallback change) {
            setState(change);
            setSheet(() {});
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.date_range),
                    label: Text(
                      _range.from == null
                          ? 'Semua tanggal'
                          : '${Dates.short(_range.from!)} – '
                                '${Dates.short(_range.to!)}',
                    ),
                    onPressed: () async {
                      final picked = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null && context.mounted) {
                        update(
                          () => _range = DateRange(
                            Dates.ymd(picked.start),
                            Dates.ymd(picked.end),
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    key: ValueKey('category-$_categoryId'),
                    initialValue: _categoryId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Semua kategori'),
                      ),
                      for (final c in data.categories)
                        DropdownMenuItem(
                          value: c.id,
                          child: Text('${c.name} (${c.kind.label})'),
                        ),
                    ],
                    onChanged: (v) => update(() => _categoryId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    key: ValueKey('account-$_accountId'),
                    initialValue: _accountId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Rekening'),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Semua rekening'),
                      ),
                      for (final a in data.accounts)
                        DropdownMenuItem(value: a.id, child: Text(a.name)),
                    ],
                    onChanged: (v) => update(() => _accountId = v),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => update(() {
                      _range = const DateRange();
                      _categoryId = null;
                      _accountId = widget.accountId;
                    }),
                    child: const Text('Atur ulang'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ledger = AppScope.of(context).ledger;
    final results = searchHistory(
      ledger,
      HistoryFilter(
        query: _search.text,
        type: _type,
        categoryId: _categoryId,
        accountId: _accountId,
        range: _range,
      ),
      _sort,
    );
    final totals = Totals.of(results);
    // Urutan berdasarkan nominal ditampilkan datar, tanpa kelompok tanggal.
    final rows = <Object>[
      if (_sort.byDate)
        for (final group in groupHistory(results, _period)) ...[
          group,
          ...group.items,
        ]
      else
        ...results,
    ];
    final title = widget.accountId == null
        ? 'Riwayat transaksi'
        : 'Riwayat ${ledger.accounts[widget.accountId]?.name ?? ''}';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Filter',
            icon: Badge(
              isLabelVisible: _hasSheetFilter,
              child: const Icon(Icons.tune),
            ),
            onPressed: _openFilters,
          ),
          PopupMenuButton<TxSort>(
            tooltip: 'Urutkan',
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (v) => setState(() => _sort = v),
            itemBuilder: (_) => [
              for (final s in TxSort.values)
                PopupMenuItem(value: s, child: Text(s.label)),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari keterangan, kategori, nominal…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final type in [null, ...TxType.values])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(type?.label ?? 'Semua'),
                      selected: _type == type,
                      onSelected: (_) => setState(() => _type = type),
                    ),
                  ),
              ],
            ),
          ),
          if (_sort.byDate)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: SegmentedButton<GroupPeriod>(
                segments: [
                  for (final p in GroupPeriod.values)
                    ButtonSegment(value: p, label: Text(p.label)),
                ],
                selected: {_period},
                onSelectionChanged: (s) => setState(() => _period = s.first),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              '${results.length} transaksi · Masuk ${money(context, totals.income)}'
              ' · Keluar ${money(context, totals.expense)}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: rows.isEmpty
                ? const Center(child: EmptyState('Tidak ada transaksi.'))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: rows.length,
                    itemBuilder: (context, i) {
                      final row = rows[i];
                      if (row is TxGroup) return _GroupHeader(row);
                      final txn = row as Txn;
                      return TxnTile(
                        txn,
                        showDate: !_sort.byDate || _period != GroupPeriod.day,
                        onTap: () => openTransactionDetail(context, txn.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.group);

  final TxGroup group;

  @override
  Widget build(BuildContext context) {
    final t = group.totals;
    final parts = [
      if (t.income > 0) '+${money(context, t.income)}',
      if (t.expense > 0) '−${money(context, t.expense)}',
      if (t.transfer > 0) '⇄ ${money(context, t.transfer)}',
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(group.label, style: Theme.of(context).textTheme.titleSmall),
          Text(parts.join('   '), style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
