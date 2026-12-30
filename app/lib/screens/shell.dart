import 'package:finora_core/finora_core.dart';
import 'package:flutter/material.dart';

import 'accounts.dart';
import 'budget.dart';
import 'history.dart';
import 'home.dart';
import 'profile.dart';
import 'transaction_form.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            onOpenHistory: () => setState(() => _index = 1),
            onOpenBudget: () => setState(() => _index = 2),
          ),
          const HistoryScreen(),
          const BudgetScreen(),
          const AccountsScreen(),
          const ProfileScreen(),
        ],
      ),
      floatingActionButton: _index < 2
          ? FloatingActionButton.extended(
              onPressed: () => openTransactionForm(context, TxType.expense),
              icon: const Icon(Icons.add),
              label: const Text('Catat'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Transaksi',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            label: 'Anggaran',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            label: 'Rekening',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
