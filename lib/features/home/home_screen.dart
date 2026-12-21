import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/motion/page_route.dart';
import '../../core/widgets/big_money.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/qirsh_mark.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/rates_repository.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/money.dart';
import '../../domain/ledger.dart';
import '../accounts/account_display.dart';
import '../entries/entries_providers.dart';
import '../inbox/inbox_providers.dart';
import '../inbox/inbox_screen.dart';
import '../quick_entry/quick_entry.dart';
import '../recurring/recurring_rules_screen.dart';
import '../recurring/upcoming_section.dart';
import '../settings/settings_screen.dart';
import '../stubs/stub_screen.dart';
import 'add_menu.dart';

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
    // Expenses are logged from the default Cash Wallet of the Default
    // Currency (ADR 0036).
    final wallets = currency == null
        ? const <AccountBalance>[]
        : balances
              .where(
                (b) =>
                    b.account.type == AccountType.cashWallet &&
                    b.account.currency == currency,
              )
              .toList();
    final wallet =
        wallets.where((b) => b.account.isDefault).firstOrNull ??
        wallets.firstOrNull;
    final flow = ref.watch(thisMonthCashFlowProvider).value;
    final pending = ref.watch(pendingCountProvider).value ?? 0;
    // The Display Currency is set in Settings (#39); Home only shows it.
    final rate = display == null ? null : ref.watch(displayRateProvider).value;
    void openInbox() => Navigator.of(
      context,
    ).push(MotionPageRoute<void>(builder: (_) => const InboxScreen()));
    return Scaffold(
      appBar: AppBar(
        // The logo, 26 px, next to the title (ADR 0029).
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const QirshMark(key: Key('homeLogo'), size: 26),
            const SizedBox(width: 8),
            Flexible(child: Text(context.tr('appTitle'))),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('openRecurring'),
            tooltip: context.tr('recurringRules'),
            onPressed: () => Navigator.of(context).push(
              MotionPageRoute<void>(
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
          IconButton(
            key: const Key('openSettings'),
            tooltip: context.tr('settings'),
            onPressed: () => Navigator.of(context).push(
              MotionPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      // Fades out above the quick-entry bar; the padding lets the last row
      // scroll clear of the fade.
      body: BottomFade(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, kBottomFade + 16),
          children: [
            // The hero: what was spent this month, read-only. The remaining
            // line joins it with Monthly Budgets (#15).
            if (flow != null && currency != null) ...[
              const SizedBox(height: 4),
              _SpentCard(
                flow: flow,
                currency: currency,
                display: display,
                rate: rate,
                onTap: () => Navigator.of(context).push(
                  MotionPageRoute<void>(
                    builder: (_) => StubScreen(title: context.tr('budgets')),
                  ),
                ),
              ),
            ],
            if (pending > 0) ...[
              const SizedBox(height: 16),
              InboxBanner(pending: pending, onTap: openInbox),
            ],
            const UpcomingSection(),
            if (balances.isNotEmpty) ...[
              SectionCaption(context.tr('nav.accounts')),
              ChipRow(
                children: [
                  for (final b in balances)
                    AccountChip(
                      icon: accountIcon(b.account.type),
                      // "Cash · EGP 555.00": the balance names the currency.
                      name: b.account.name ?? context.tr('cash'),
                      balance: b.balance,
                      owed: b.account.type.owesBelowZero,
                      warn: b.account.type.warnsBelowZero(b.balance),
                    ),
                ],
              ),
            ],
            if (flow != null)
              _CashFlowRows(flow, displayCurrency: display, displayRate: rate),
          ],
        ),
      ),
      bottomNavigationBar: wallet == null
          ? null
          : SafeArea(
              top: false,
              child: QuickEntryBar(
                onSubmit: (text) => runQuickEntry(context, ref, text),
                onAdd: () => showAddMenuSheet(
                  context,
                  account: wallet.account,
                ),
              ),
            ),
    );
  }
}

/// The SPENT THIS MONTH card: tappable, with a "Budgets ›" link and the
/// Display Currency line under the hero (canvas row 19 `HomeEntry`).
class _SpentCard extends StatelessWidget {
  const _SpentCard({
    required this.flow,
    required this.currency,
    required this.display,
    required this.rate,
    required this.onTap,
  });

  final CashFlow flow;
  final String currency;
  final String? display;
  final RateLookup? rate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final money = flow.moneyOut.minorUnits < 0
        ? Money(0, currency)
        : flow.moneyOut;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        key: const Key('homeSpentCard'),
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('spentThisMonth').toUpperCase(),
                      style: theme.textTheme.labelSmall!.copyWith(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                        letterSpacing: arabic ? 0 : 1.3,
                        fontWeight: arabic ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    context.tr('budgets'),
                    style: theme.textTheme.bodySmall!.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: scheme.primary,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 14,
                    color: scheme.primary,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              BigMoney(key: const Key('hero'), money, size: 44),
              if (display != null && rate != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: DisplayCurrencyLine(
                    money,
                    currency: display!,
                    rate: rate!.rate,
                  ),
                ),
              _FlowNotes(flow),
            ],
          ),
        ),
      ),
    );
  }
}

/// Under the hero: the Entries it could not count, and that its totals are
/// approximate.
class _FlowNotes extends ConsumerWidget {
  const _FlowNotes(this.flow);

  final CashFlow flow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muted = Theme.of(context).textTheme.bodyMedium!.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (flow.uncounted > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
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
            padding: const EdgeInsets.only(top: 6),
            child: Text(context.tr('approximateTotals'), style: muted),
          ),
      ],
    );
  }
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
    final label = Theme.of(
      context,
    ).textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w600);
    final muted = Theme.of(context).textTheme.bodyMedium!.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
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
                child: DisplayCurrencyLine(
                  shown,
                  currency: displayCurrency!,
                  rate: rate.rate,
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
        if (displayRate?.stale ?? false)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(context.tr('olderRateNote'), style: muted),
          ),
      ],
    );
  }
}
