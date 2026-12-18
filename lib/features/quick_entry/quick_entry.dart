import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/number_marks.dart';
import '../../core/motion/page_route.dart';
import '../../core/format_money.dart';
import '../../core/widgets/snackbars.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/quick_entry_parser.dart';
import '../accounts/accounts_providers.dart';
import '../entries/entries_providers.dart';
import 'quick_entry_confirm_screen.dart';

/// The parser quick entry uses. The one place a rule parser is named, so a
/// phone's model can replace it in v2 (ADR 0021).
final quickEntryParserProvider = Provider<QuickEntryParser>(
  (ref) => RuleQuickEntryParser(),
);

/// The Category corrections to suggest, by keyword, live (ADR 0021).
final categoryRulesProvider = StreamProvider<Map<String, String>>(
  (ref) => ref.watch(categoryRulesRepositoryProvider).watchAll(),
);

/// What the parser should know: the Default Currency, the bank and credit
/// Accounts with their Debit Cards, and the Categories and the corrections
/// made to them. Home watches it, so it is ready when a line is typed. Its
/// `today` is only a placeholder; [runQuickEntry] sets the real day. Null
/// until onboarding has set the Default Currency.
final quickEntryContextProvider = FutureProvider<QuickEntryContext?>((
  ref,
) async {
  final categories = await ref.watch(categoriesProvider.future);
  final rules = await ref.watch(categoryRulesProvider.future);
  final cards = await ref.watch(debitCardsProvider.future);
  final balances = await ref.watch(balancesProvider.future);
  final settings = await ref.watch(settingsProvider.future);
  final marks = await ref.watch(numberMarksProvider.future);
  if (settings == null) return null;
  final ids = {for (final c in categories) c.id};
  return QuickEntryContext(
    defaultCurrency: settings.defaultCurrency,
    marks: marks,
    today: CalendarDay.of(ref.read(clockProvider)()),
    categoryIds: {
      for (final c in categories)
        if (c.builtIn != null) c.builtIn!: c.id,
    },
    // A rule for a Category that has since been deleted is ignored.
    learned: {
      for (final e in rules.entries)
        if (ids.contains(e.value)) e.key: e.value,
    },
    accounts: [
      for (final b in balances)
        if (b.account.type != AccountType.cashWallet)
          ParserAccount(
            id: b.account.id,
            currency: b.account.currency,
            names: [
              if (b.account.name != null) b.account.name!,
              for (final d in cards)
                if (d.bankAccountId == b.account.id) d.name,
            ],
            last4s: [
              for (final d in cards)
                if (d.bankAccountId == b.account.id) d.last4,
            ],
          ),
    ],
  );
});

/// Reads [text] and, when it is clear, opens the confirm screen. Returns
/// whether an Expense was saved. A line that can't be read says so and saves
/// nothing, and nothing happens before the app is set up.
Future<bool> runQuickEntry(
  BuildContext context,
  WidgetRef ref,
  String text,
) async {
  if (text.trim().isEmpty) return false;
  final known = await ref.read(quickEntryContextProvider.future);
  if (known == null) return false;
  final ParsedExpense? read;
  try {
    read = ref
        .read(quickEntryParserProvider)
        .parse(
          text,
          known.copyWith(today: CalendarDay.of(ref.read(clockProvider)())),
        );
  } on AccountCurrencyMismatch catch (e) {
    // The line is clear, so say what is wrong with it.
    if (!context.mounted) return false;
    final name = e.account.names.firstOrNull ?? e.account.last4s.firstOrNull;
    showInfoSnackbar(
      ScaffoldMessenger.of(context),
      context.tr(
        'quickEntryAccountCurrency',
        namedArgs: {
          'account': isolate(name ?? ''),
          'accountCurrency': e.account.currency,
          'amountCurrency': e.amountCurrency,
        },
      ),
    );
    return false;
  }
  if (!context.mounted) return false;
  final parsed = read;
  if (parsed == null) {
    showInfoSnackbar(
      ScaffoldMessenger.of(context),
      context.tr('quickEntryUnreadable'),
    );
    return false;
  }
  return await Navigator.of(context).push<bool>(
        MotionPageRoute<bool>(
          builder: (_) => QuickEntryConfirmScreen(parsed: parsed),
        ),
      ) ??
      false;
}
