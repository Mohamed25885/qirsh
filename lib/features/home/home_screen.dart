import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/money_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/money.dart';
import '../../domain/ledger.dart';
import '../accounts/account_display.dart';
import '../entries/entries_providers.dart';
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
    final flow = ref.watch(thisMonthCashFlowProvider).value;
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
          if (flow != null) _CashFlowRows(flow),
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

/// Money in, money out and External inflows for this month. External is its
/// own line, never part of money in (ADR 0016).
class _CashFlowRows extends StatelessWidget {
  const _CashFlowRows(this.flow);

  final CashFlow flow;

  @override
  Widget build(BuildContext context) {
    final label = Theme.of(context).textTheme.bodyLarge!
        .copyWith(fontWeight: FontWeight.w600);
    Widget row(String key, Money money, {bool income = false}) {
      // Refunds above spending make a negative total, which is not shown as
      // "below zero": it is money back, in words.
      final back = money.minorUnits < 0;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(child: Text(context.tr(key), style: label)),
            const SizedBox(width: 12),
            // Flexible, so a long amount wraps instead of overflowing.
            Flexible(
              child: MoneyText(
                back ? -money : money,
                income: income,
                style: label,
              ),
            ),
            if (back) ...[
              const SizedBox(width: 6),
              Text(context.tr('moneyBack'), style: label),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCaption(context.tr('thisMonth')),
        InsetGroupedRows(
          children: [
            row('moneyIn', flow.moneyIn, income: flow.moneyIn.minorUnits > 0),
            row('moneyOut', flow.moneyOut),
            row('externalIn', flow.externalIn),
          ],
        ),
      ],
    );
  }
}
