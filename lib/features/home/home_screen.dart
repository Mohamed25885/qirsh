import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format_money.dart';
import '../../data/accounts_repository.dart';
import '../entries/log_expense_screen.dart';
import '../settings/settings_provider.dart';
import 'home_providers.dart';

/// Home Mode: every Account's balance, and a button to log an Expense.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final balances = ref.watch(balancesProvider).value ?? [];
    final currency = ref.watch(settingsProvider).value?.defaultCurrency;
    // Expenses are logged from the Cash Wallet in the Default Currency.
    final walletId = currency == null
        ? null
        : AccountsRepository.cashWalletId(currency);
    final wallet = balances
        .map((b) => b.account)
        .where((a) => a.id == walletId)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('appTitle'))),
      body: ListView(
        children: [
          for (final (:account, :balance) in balances)
            ListTile(
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title: Text(context.tr('cashWallet')),
              subtitle: Text(account.currency),
              trailing: Text(
                formatMoney(balance, locale),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
        ],
      ),
      floatingActionButton: wallet == null
          ? null
          : FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: Text(context.tr('logExpense')),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LogExpenseScreen(account: wallet),
                ),
              ),
            ),
    );
  }
}
