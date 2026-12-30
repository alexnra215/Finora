import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state.dart';
import '../theme.dart';

const categoryIcons = <String, IconData>{
  'food': Icons.restaurant_outlined,
  'drink': Icons.local_cafe_outlined,
  'transport': Icons.directions_bus_outlined,
  'fuel': Icons.local_gas_station_outlined,
  'vehicle': Icons.build_outlined,
  'laundry': Icons.local_laundry_service_outlined,
  'shopping': Icons.shopping_bag_outlined,
  'internet': Icons.wifi,
  'entertainment': Icons.sports_esports_outlined,
  'personal': Icons.person_outline,
  'family': Icons.family_restroom_outlined,
  'gift': Icons.card_giftcard_outlined,
  'fee': Icons.receipt_long_outlined,
  'health': Icons.favorite_outline,
  'salary': Icons.work_outline,
  'extra': Icons.add_card_outlined,
  'bonus': Icons.stars_outlined,
  'business': Icons.storefront_outlined,
  'education': Icons.school_outlined,
  'home': Icons.home_outlined,
  'other': Icons.category_outlined,
};

IconData accountIcon(AccountType type) => switch (type) {
  AccountType.bank => Icons.account_balance_outlined,
  AccountType.ewallet => Icons.account_balance_wallet_outlined,
  AccountType.cash => Icons.payments_outlined,
  AccountType.emoney => Icons.contactless_outlined,
  AccountType.savings => Icons.savings_outlined,
  AccountType.emergency => Icons.health_and_safety_outlined,
  AccountType.investment => Icons.trending_up,
};

/// Nominal yang menghormati pengaturan "sembunyikan saldo".
String money(BuildContext context, int amount) =>
    AppScope.of(context).hideBalances ? 'Rp••••••' : Money.format(amount);

void showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text('Gagal: $error')));
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}

class SectionCard extends StatelessWidget {
  const SectionCard({super.key, this.title, required this.child});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(title!, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.message, {super.key, this.icon = Icons.inbox_outlined});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: color),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: color),
          ),
        ],
      ),
    );
  }
}

class TxnTile extends StatelessWidget {
  const TxnTile(this.txn, {super.key, this.onTap, this.showDate = false});

  final Txn txn;
  final VoidCallback? onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final ledger = AppScope.of(context).ledger;
    final category = ledger.categories[txn.categoryId];
    final source = ledger.accounts[txn.sourceAccountId]?.name;
    final destination = ledger.accounts[txn.destinationAccountId]?.name;
    final (icon, color, sign) = switch (txn.type) {
      TxType.income => (
        categoryIcons[category?.icon] ?? Icons.south_west,
        FinoraColors.income(context),
        '+',
      ),
      TxType.expense => (
        categoryIcons[category?.icon] ?? Icons.north_east,
        FinoraColors.expense(context),
        '−',
      ),
      TxType.transfer => (
        Icons.swap_horiz,
        Theme.of(context).colorScheme.onSurfaceVariant,
        '',
      ),
    };
    final title = txn.description.isNotEmpty
        ? txn.description
        : category?.name ?? txn.type.label;
    final account = txn.type == TxType.transfer
        ? '$source → $destination'
        : source ?? destination ?? '';
    final details = [
      if (showDate) Dates.short(txn.date),
      txn.time,
      if (category != null) category.name,
      account,
      if (txn.status == TxStatus.pending) 'Tertunda',
    ].join(' · ');
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
        child: Icon(icon),
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(details, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Text(
        '$sign${money(context, txn.amount)}',
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = Money.formatTyping(newValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Teks awal kolom nominal; kosong untuk nol.
String amountText(int minor) =>
    minor == 0 ? '' : Money.format(minor, symbol: false);

class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    required this.label,
    this.required = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final bool required;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [_RupiahInputFormatter()],
      decoration: InputDecoration(labelText: label, prefixText: 'Rp '),
      validator: (value) {
        final text = value ?? '';
        if (text.isEmpty) return required ? 'Wajib diisi' : null;
        final amount = Money.parse(text);
        if (amount == null) return 'Nominal tidak valid';
        if (required && amount == 0) return 'Harus lebih dari nol';
        return null;
      },
    );
  }
}
