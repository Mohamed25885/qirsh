import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format_money.dart';
import '../../core/l10n/app_localizations.dart';
import '../../data/accounts_repository.dart';
import '../entries/log_expense_screen.dart';
import '../settings/settings_provider.dart';
import 'home_providers.dart';

/// Home Mode: every Account's balance, and a button to log an Expense.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final balances = ref.watch(balancesProvider).value ?? [];
    final currency = ref.watch(settingsProvider).value?.defaultCurrency;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: ListView(
        children: [
          for (final account in balances)
            ListTile(
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title: Text(l10n.cashWallet),
              subtitle: Text(account.balance.currency),
              trailing: Text(
                formatMoney(account.balance, locale),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
        ],
      ),
      floatingActionButton: currency == null
          ? null
          : FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: Text(l10n.logExpense),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LogExpenseScreen(
                    accountId: AccountsRepository.cashWalletId(currency),
                    currency: currency,
                  ),
                ),
              ),
            ),
    );
  }
}
