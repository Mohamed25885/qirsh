import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/big_money.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/default_title.dart';
import '../../domain/entry.dart';
import '../../domain/quick_entry_parser.dart';
import '../../domain/rate.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import '../entries/foreign_spend.dart';
import '../entries/rate_dialog.dart';
import '../entries/title_fields.dart';

/// The quick confirm step of quick entry: what the parser read, with the
/// Category changeable. Save records a Confirmed Expense and cancelling
/// records nothing (ADR 0021). Pops true when it saved.
///
/// An Expense in a foreign currency shows its Day's Rate, as the Add Entry
/// form does: the fetched or stale rate, or one the user types when there is
/// none (ADR 0017), so saving is never blocked.
///
/// // shortcut: no field for the Paid Date or the Account here, until real use
/// asks for them; the full form has them.
class QuickEntryConfirmScreen extends ConsumerStatefulWidget {
  const QuickEntryConfirmScreen({super.key, required this.parsed});

  final ParsedExpense parsed;

  @override
  ConsumerState<QuickEntryConfirmScreen> createState() => _ConfirmState();
}

class _ConfirmState extends ConsumerState<QuickEntryConfirmScreen> {
  late String _categoryId = widget.parsed.categoryId;
  late final _title = TextEditingController(text: widget.parsed.title);
  final _description = TextEditingController();
  bool _saving = false;

  /// A rate the user typed. It is for this Expense's currency and Paid Date,
  /// which don't change on this screen.
  Rate? _typedRate;
  bool _rateError = false;
  final _foreign = ForeignSpend();

  /// The bank or card the line named; null for a Cash Wallet.
  Account? _named(List<AccountBalance> accounts) => accounts
      .where((b) => b.account.id == widget.parsed.accountId)
      .firstOrNull
      ?.account;

  /// The conversion to [account]'s currency; null when it is the amount's
  /// (ADR 0025).
  DayRateKey? _foreignKey(Account? account) =>
      account == null || account.currency == widget.parsed.amount.currency
      ? null
      : (
          from: widget.parsed.amount.currency,
          to: account.currency,
          day: widget.parsed.paidDate,
        );

  /// The currency that still needs a rate into [home]: the Account's, unless
  /// what was paid is in [home] itself.
  bool _needsHomeRate(String? home, DayRateKey? conversion) =>
      home != null &&
      widget.parsed.amount.currency != home &&
      conversion?.to != home;

  String _ledger(DayRateKey? conversion) =>
      conversion?.to ?? widget.parsed.amount.currency;

  DayRateKey _rateKey(String home, String from) => (
    from: from,
    to: home,
    day: widget.parsed.paidDate,
  );

  Future<void> _typeRate(String home, String from) async {
    final rate = await showRateDialog(
      context,
      currency: from,
      home: home,
    );
    if (rate != null) {
      setState(() {
        _typedRate = rate;
        _rateError = false;
      });
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _foreign.dispose();
    super.dispose();
  }

  /// What an empty Title falls back to: the chosen Category's name.
  String _fallbackTitle() {
    final category = categoryById(
      ref.read(categoriesProvider).value ?? [],
      _categoryId,
    );
    return defaultTitle(
      type: EntryType.expense,
      categoryLabel: category == null ? null : categoryLabel(context, category),
      tr: context.tr,
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    final p = widget.parsed;
    final home = ref.read(settingsProvider).value?.defaultCurrency;
    final conversion = _foreignKey(
      _named(ref.read(balancesProvider).value ?? const []),
    );
    if (conversion != null) {
      if (!_foreign.feeValid(ref, conversion.to)) return;
      if (_foreign.typed(conversion) == null &&
          ref.read(dayRateProvider(conversion)).value == null) {
        setState(() => _rateError = true);
        return;
      }
    }
    final foreign = _needsHomeRate(home, conversion);
    final typed = _typedRate == null || home == null
        ? null
        : DayRate(_typedRate!, home, RateKind.manual);
    // Without a rate there is nothing to convert with: ask for one, as the
    // Add Entry form does.
    if (foreign &&
        typed == null &&
        ref
                .read(dayRateProvider(_rateKey(home!, _ledger(conversion))))
                .value ==
            null) {
      setState(() => _rateError = true);
      return;
    }
    final fallback = _fallbackTitle();
    final feeTitle = context.tr('foreignFee');
    final wallets = ref.read(balancesProvider).value ?? const [];
    final defaultWallet = wallets
        .where(
          (b) =>
              b.account.type == AccountType.cashWallet &&
              b.account.currency == p.amount.currency &&
              b.account.isDefault,
        )
        .firstOrNull;
    setState(() => _saving = true);
    final saved = await saveOrShowError(
      context,
      () => ref
          .read(entriesRepositoryProvider)
          .logExpense(
            title: _title.text.trim().isEmpty ? fallback : _title.text,
            description: _description.text,
            accountId:
                p.accountId ??
                defaultWallet?.account.id ??
                AccountsRepository.cashWalletId(p.amount.currency),
            amount: p.amount,
            categoryId: _categoryId,
            paidDate: p.paidDate,
            dayRate: typed,
            conversion: conversion == null ? null : _foreign.typed(conversion),
            fee: conversion == null
                ? null
                : _foreign.feeAmount(ref, conversion.to),
            feeTitle: feeTitle,
          ),
    );
    if (!saved) {
      if (mounted) setState(() => _saving = false);
      return;
    }
    // The Expense is saved either way: a rule that can't be kept only means
    // the correction isn't suggested next time.
    final keyword = p.keyword;
    if (keyword != null && _categoryId != p.categoryId) {
      try {
        await ref
            .read(categoryRulesRepositoryProvider)
            .remember(keyword, _categoryId);
      } catch (error) {
        debugPrint('Category rule not kept: $error');
      }
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.parsed;
    final categories = ref.watch(categoriesProvider).value ?? [];
    final accounts = ref.watch(balancesProvider).value ?? [];
    final cashWallets = accounts
        .where(
          (b) =>
              b.account.type == AccountType.cashWallet &&
              b.account.currency == p.amount.currency,
        )
        .toList();
    final defaultWallet =
        cashWallets.where((b) => b.account.isDefault).firstOrNull ??
        cashWallets.firstOrNull;
    final account = p.accountId != null
        ? accounts.where((b) => b.account.id == p.accountId)
        : [?defaultWallet];
    final accountLabel = account.isNotEmpty
        // The user's own name, in an isolate: it may mix scripts.
        ? isolate(account.first.account.name ?? context.tr('cash'))
        : context.tr('cash');
    final day = DateTime(p.paidDate.year, p.paidDate.month, p.paidDate.day);
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final named = _named(accounts);
    final conversion = _foreignKey(named);
    final conversionRate = conversion == null
        ? null
        : _foreign.watchRate(ref, conversion);
    final currency = _ledger(conversion);
    final foreign = _needsHomeRate(home, conversion);
    final lookup = foreign
        ? ref.watch(dayRateProvider(_rateKey(home!, currency)))
        : null;
    final shownRate = !foreign
        ? null
        : _typedRate != null
        ? DayRate(_typedRate!, home!, RateKind.manual)
        : lookup?.value;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('confirmExpense'))),
      // Not lazy, so the Day's Rate row is built even below the fold.
      body: BottomFade(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, kBottomFade + 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              BigMoney(p.amount),
              if (conversion != null)
                ForeignSpendCard(
                  spend: _foreign,
                  amount: p.amount,
                  rateKey: conversion,
                  account: named!,
                  onChanged: () => setState(() => _rateError = false),
                ),
              // Typed words are the Title; with none, the Category names it.
              TitleFields(
                title: _title,
                description: _description,
                titleRequired: false,
                titleHint: _fallbackTitle(),
              ),
              SectionCaption(context.tr('category')),
              CategoryGrid(
                categories: [
                  for (final c in categories) categoryChoice(context, c),
                ],
                selected: _categoryId,
                onSelected: (id) => setState(() => _categoryId = id),
              ),
              const SizedBox(height: 8),
              if (_rateError &&
                  (foreign && shownRate == null ||
                      conversion != null && conversionRate == null))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    context.tr('rateRequired'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              InsetGroupedRows(
                children: [
                  ValueRow(label: context.tr('account'), value: accountLabel),
                  if (foreign)
                    DayRateTile(
                      currency: currency,
                      home: home!,
                      loading: lookup!.isLoading && _typedRate == null,
                      amount: conversion == null
                          ? p.amount
                          : conversionRate?.rate.convert(p.amount, currency),
                      rate: shownRate,
                      onTap: () => _typeRate(home, currency),
                    ),
                  ValueRow(
                    label: context.tr('paidDate'),
                    value: formatDay(
                      day,
                      Localizations.localeOf(context).toLanguageTag(),
                      arabicIndicDigits: ref.arabicIndic,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              TextButton(
                onPressed: _saving
                    ? null
                    : () => Navigator.of(context).pop(false),
                child: Text(context.tr('cancel')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PillButton(
                  label: _foreign.saveLabel(
                    context,
                    ref,
                    conversion == null
                        ? null
                        : conversionRate?.rate.convert(
                            p.amount,
                            conversion.to,
                          ),
                  ),
                  onPressed: _saving ? null : _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
