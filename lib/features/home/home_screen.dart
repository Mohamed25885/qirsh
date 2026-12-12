import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/money_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../accounts/account_display.dart';
import '../entries/log_expense_screen.dart';

/// Home Mode: the Cash Wallet's balance as the hero figure, every Account
/// and its balance as a chip when there is more than one, and the quick-entry bar to log an Expense.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balances = ref.watch(balancesProvider).value ?? [];
    final currency = ref.watch(settingsProvider).value?.defaultCurrency;
    // Expenses are logged from the Cash Wallet in the Default Currency.
    final walletId = currency == null
        ? null
        : AccountsRepository.cashWalletId(currency);
    final wallet = balances.where((b) => b.account.id == walletId).firstOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('appTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          if (wallet != null) ...[
            SectionCaption(context.tr('cashWallet')),
            MoneyText(wallet.balance, hero: true),
          ],
          // The hero already shows the one Account there is.
          if (balances.length > 1) ...[
            SectionCaption(context.tr('nav.accounts')),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final b in balances)
                    AccountChip(
                      icon: accountIcon(b.account.type),
                      name: accountName(context, b.account),
                      balance: b.balance,
                      owed: b.account.type.owesBelowZero,
                      warn: b.account.type.warnsBelowZero(b.balance),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: wallet == null
          ? null
          : SafeArea(
              top: false,
              child: QuickEntryBar(
                onAdd: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LogExpenseScreen(account: wallet.account),
                  ),
                ),
              ),
            ),
    );
  }
}
