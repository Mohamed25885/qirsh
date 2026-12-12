import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/widgets.dart';
import '../../core/format_money.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/money.dart';
import 'account_display.dart';
import 'account_form_screen.dart';
import 'accounts_providers.dart';

/// The Accounts tab: Bank Accounts (with their Debit Cards), Credit Cards and
/// Cash Wallets, each with its balance, and buttons to add more.
class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balances = ref.watch(balancesProvider).value ?? [];
    final cards = ref.watch(debitCardsProvider).value ?? [];
    Widget section(String caption, AccountType type) {
      final rows = [
        for (final b in balances)
          if (b.account.type == type) b,
      ];
      if (rows.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionCaption(context.tr(caption)),
          InsetGroupedRows(
            children: [
              for (final b in rows)
                _AccountTile(
                  b,
                  debitCards: [
                    for (final d in cards)
                      if (d.bankAccountId == b.account.id) d,
                  ],
                ),
            ],
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('nav.accounts'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          section('bankAccounts', AccountType.bankAccount),
          section('creditCards', AccountType.creditCard),
          section('cashWallets', AccountType.cashWallet),
          const SizedBox(height: 24),
          FilledButton.tonal(
            onPressed: () => _open(context, AccountType.bankAccount),
            child: Text(context.tr('addBankAccount')),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: () => _open(context, AccountType.creditCard),
            child: Text(context.tr('addCreditCard')),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, AccountType type) => Navigator.of(context)
      .push(
        MaterialPageRoute<void>(builder: (_) => AccountFormScreen(type: type)),
      );
}

class _AccountTile extends ConsumerWidget {
  const _AccountTile(this.item, {required this.debitCards});

  final AccountBalance item;
  final List<DebitCard> debitCards;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = item.account;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final isCredit = account.type == AccountType.creditCard;
    final isWallet = account.type == AccountType.cashWallet;
    final warn = item.balance.minorUnits < 0 && !isCredit;
    return ListTile(
      leading: Icon(accountIcon(account.type)),
      title: Text(accountName(context, account)),
      // The balance sits under the name, not beside it, so a long amount never
      // squeezes the name on a small phone.
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MoneyText(
            item.balance,
            owed: isCredit,
            style: theme.textTheme.bodyLarge,
          ),
          if (warn)
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    context.tr('belowZeroWarning'),
                    style: muted.copyWith(color: theme.colorScheme.error),
                  ),
                ),
              ],
            ),
          if (isCredit) ...[
            Wrap(
              spacing: 4,
              children: [
                Text(context.tr('creditLimit'), style: muted),
                MoneyText(
                  Money(account.creditLimit!, account.currency),
                  style: muted,
                ),
              ],
            ),
            Text(
              '${context.tr('statementDay')} ${ref.digits('${account.statementDay}')}'
              ' · ${context.tr('dueDay')} ${ref.digits('${account.dueDay}')}',
              style: muted,
            ),
          ],
          for (final d in debitCards)
            Text(
              '${context.tr('debitCard')}: ${d.name} '
              '$ltrIsolateStart•••• ${ref.digits(d.last4)}$ltrIsolateEnd',
              style: muted,
            ),
        ],
      ),
      trailing: isWallet ? null : const Icon(Icons.chevron_right),
      onTap: isWallet
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    AccountFormScreen(type: account.type, account: account),
              ),
            ),
    );
  }
}
