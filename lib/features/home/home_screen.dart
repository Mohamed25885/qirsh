import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/rates_repository.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/money.dart';
import '../../domain/ledger.dart';
import '../accounts/account_display.dart';
import '../entries/entries_providers.dart';
import '../entries/add_entry_screen.dart';
import '../inbox/inbox_providers.dart';
import '../inbox/inbox_screen.dart';
import '../quick_entry/quick_entry.dart';
import '../recurring/recurring_rules_screen.dart';
import '../recurring/upcoming_section.dart';

/// Home Mode: the Cash Wallet's balance as the hero figure, every Account
/// and its balance as a chip when there is more than one, and the quick-entry bar to log an Expense.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Kept loaded, so a line typed in the bar is read at once.
    ref.watch(quickEntryContextProvider);
    final balances = ref.watch(balancesProvider).value ?? [];
    final settings = ref.watch(settingsProvider).value;
    final currency = settings?.defaultCurrency;
    final display = settings?.displayCurrency;
    // Expenses are logged from the Cash Wallet in the Default Currency.
    final walletId = currency == null
        ? null
        : AccountsRepository.cashWalletId(currency);
    final flow = ref.watch(thisMonthCashFlowProvider).value;
    final pending = ref.watch(pendingCountProvider).value ?? 0;
    void openInbox() =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const InboxScreen()));
    final wallet = balances.where((b) => b.account.id == walletId).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('appTitle')),
        actions: [
          IconButton(
            key: const Key('openRecurring'),
            tooltip: context.tr('recurringRules'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const RecurringRulesScreen(),
              ),
            ),
            icon: const Icon(Icons.event_repeat_outlined),
          ),
          IconButton(
            key: const Key('openInbox'),
            tooltip: context.tr('inbox'),
            onPressed: openInbox,
            icon: Badge(
              isLabelVisible: pending > 0,
              label: Text(ref.digits('$pending')),
              child: const Icon(Icons.inbox_outlined),
            ),
          ),
        ],
      ),
      // Fades out above the quick-entry bar; the padding lets the last row
      // scroll clear of the fade.
      body: BottomFade(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, kBottomFade + 16),
          children: [
            if (wallet != null) ...[
              SectionCaption(context.tr('cashWallet')),
              MoneyText(wallet.balance, hero: true),
            ],
            if (pending > 0) ...[
              const SizedBox(height: 16),
              InboxBanner(pending: pending, onTap: openInbox),
            ],
            const UpcomingSection(),
            // The hero already shows the one Account there is.
            if (balances.length > 1) ...[
              SectionCaption(context.tr('nav.accounts')),
              ChipRow(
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
            ],
            if (flow != null)
              _CashFlowRows(
                flow,
                displayCurrency: display,
                displayRate: ref.watch(displayRateProvider).value,
              ),
            if (currency != null) ...[
              SectionCaption(context.tr('displayCurrency')),
              InsetGroupedRows(
                children: [
                  ListTile(
                    key: const Key('displayCurrency'),
                    title: Text(context.tr('displayCurrency')),
                    trailing: Text(display ?? context.tr('none')),
                    onTap: () => _pickDisplay(context, ref, currency),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: wallet == null
          ? null
          : SafeArea(
              top: false,
              child: QuickEntryBar(
                onSubmit: (text) => runQuickEntry(context, ref, text),
                onAdd: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AddEntryScreen(account: wallet.account),
                  ),
                ),
              ),
            ),
    );
  }
}

/// Asks for the Display Currency; "None" clears it.
Future<void> _pickDisplay(
  BuildContext context,
  WidgetRef ref,
  String defaultCurrency,
) async {
  final picked = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const CurrencySheet(allowNone: true),
  );
  // The Default Currency is already what totals are in.
  if (picked == null || picked == defaultCurrency) return;
  await ref
      .read(settingsRepositoryProvider)
      .setDisplayCurrency(picked.isEmpty ? null : picked);
}

/// Money in, money out and External inflows for this month. External is its
/// own line, never part of money in (ADR 0016).
class _CashFlowRows extends ConsumerWidget {
  const _CashFlowRows(this.flow, {this.displayCurrency, this.displayRate});

  final CashFlow flow;

  /// The Display Currency and the latest rate to it: each total gets its
  /// equivalent underneath (ADR 0004).
  final String? displayCurrency;
  final RateLookup? displayRate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = Theme.of(context).textTheme.bodyLarge!
        .copyWith(fontWeight: FontWeight.w600);
    final muted = Theme.of(context).textTheme.bodyMedium!
        .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    Widget row(String key, Money money, {bool income = false}) {
      // Refunds above spending make a negative total, which is not shown as
      // "below zero": it is money back, in words.
      final back = money.minorUnits < 0;
      final shown = back ? -money : money;
      final rate = displayRate;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(context.tr(key), style: label)),
                const SizedBox(width: 12),
                // Flexible, so a long amount wraps instead of overflowing.
                Flexible(
                  child: MoneyText(shown, income: income, style: label),
                ),
                if (back) ...[
                  const SizedBox(width: 6),
                  Text(context.tr('moneyBack'), style: label),
                ],
              ],
            ),
            if (rate != null && displayCurrency != null)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Wrap(
                  spacing: 6,
                  children: [
                    Text(context.tr('about'), style: muted),
                    MoneyText(
                      rate.rate.convert(shown, displayCurrency!),
                      style: muted,
                    ),
                  ],
                ),
              ),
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
        if (flow.uncounted > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              context.tr(
                'entriesNotCounted',
                args: [ref.digits('${flow.uncounted}')],
              ),
              style: muted,
            ),
          ),
        if (flow.approximate)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(context.tr('approximateTotals'), style: muted),
          ),
        if (displayRate?.stale ?? false)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(context.tr('olderRateNote'), style: muted),
          ),
      ],
    );
  }
}
