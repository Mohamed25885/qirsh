import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/account_field_row.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/installment.dart';
import '../../domain/rate.dart';
import '../entries/entries_providers.dart';
import '../entries/rate_dialog.dart';
import 'installment_plan_screen.dart';
import 'installment_widgets.dart';

/// The New Installment Plan form (canvas InstallmentNew, InstallmentZero,
/// InstallmentBad; ADR 0038): name, principal, the rate as quoted and its
/// type, period, first due date and the Account charged, with a live preview
/// of each Installment and the True Cost.
class NewInstallmentScreen extends ConsumerStatefulWidget {
  const NewInstallmentScreen({super.key});

  @override
  ConsumerState<NewInstallmentScreen> createState() =>
      _NewInstallmentScreenState();
}

class _NewInstallmentScreenState extends ConsumerState<NewInstallmentScreen> {
  final _name = TextEditingController();
  final _amount = HeroAmountController();
  final _rate = TextEditingController();
  FinancingMethod _method = FinancingMethod.flat;
  RateBasis _basis = RateBasis.annual;
  int _months = 12;
  String? _accountId;
  late DateTime _firstDue;
  bool _initialised = false;
  bool _saving = false;

  /// A rate the user typed (ADR 0017), and the currency and day it was typed
  /// for: it stops applying when either changes.
  Rate? _typedRate;
  String? _typedFor;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    _initialised = true;
    final now = ref.read(clockProvider)();
    // The first due date defaults to the same day next month, as the canvas
    // shows (25 Oct for a plan made in late September).
    _firstDue = DateTime(now.year, now.month + 1, now.day);
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _rate.dispose();
    super.dispose();
  }

  /// The Account the plan is charged to: the picked one while it exists,
  /// else the Default Currency's default Cash Wallet, else the first.
  Account? _chargedAccount(List<AccountBalance> accounts, String? home) {
    final picked = accounts
        .where((b) => b.account.id == _accountId)
        .firstOrNull;
    if (picked != null) return picked.account;
    return accounts
            .where(
              (b) =>
                  b.account.type == AccountType.cashWallet &&
                  b.account.currency == home &&
                  b.account.isDefault,
            )
            .firstOrNull
            ?.account ??
        accounts.firstOrNull?.account;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _firstDue,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _firstDue = picked);
  }

  /// The one Account picker (ADR 0035): the existing AccountFieldRow plus
  /// showAccountSheet. Every Account is offered, in any currency, so a plan
  /// can be repaid from a foreign one; the picked Account sets the plan's
  /// currency.
  Future<void> _pickAccount() async {
    final accounts = ref.read(balancesProvider).value ?? const [];
    final entries = [
      for (final b in accounts)
        AccountSheetEntry(account: b.account, balance: b.balance),
    ];
    final picked = await showAccountSheet(
      context,
      entries: entries,
      selectedId: _accountId,
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    setState(() => _accountId = picked);
  }

  /// Picks the amount's currency the way Add Expense does: the currency pill
  /// opens the CurrencySheet, and the plan is then charged to that currency's
  /// Cash Wallet.
  Future<void> _pickCurrency(String current) async {
    final code = await showCurrencySheet(
      context,
      selected: current,
    );
    if (code == null || !mounted) return;
    final wallet = await ref
        .read(accountsRepositoryProvider)
        .pendingCashWallet(code);
    if (!mounted) return;
    setState(() => _accountId = wallet.id);
  }

  /// Types the Day's Rate, as Add Expense does (ADR 0017).
  Future<void> _typeRate(String currency, String home) async {
    final rate = await showRateDialog(context, currency: currency, home: home);
    if (rate == null || !mounted) return;
    setState(() {
      _typedRate = rate;
      _typedFor = '$currency@${CalendarDay.of(_firstDue)}';
    });
  }

  Future<void> _save(String currency, int rateBp) async {
    if (_saving) return;
    final name = _name.text.trim();
    final principal = ref.parseMoney(_amount.text, currency);
    final accountId = _accountId;
    if (name.isEmpty || principal == null || accountId == null) return;
    setState(() => _saving = true);
    String? id;
    final saved = await saveOrShowError(
      context,
      () async {
        id = await ref
            .read(installmentsRepositoryProvider)
            .addPlan(
              name: name,
              principal: principal,
              rateBp: rateBp,
              method: _method,
              rateBasis: _basis,
              months: _months,
              firstDue: CalendarDay.of(_firstDue),
              accountId: accountId,
            );
      },
    );
    if (!mounted) return;
    if (!saved) {
      setState(() => _saving = false);
      return;
    }
    Navigator.of(context).pushReplacement(
      MotionPageRoute<void>(
        builder: (_) => InstallmentPlanScreen(planId: id!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accounts = ref.watch(balancesProvider).value ?? const [];
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final account = _chargedAccount(accounts, home);
    _accountId ??= account?.id;
    final currency = account?.currency ?? home ?? 'EGP';
    final locale = Localizations.localeOf(context).toLanguageTag();
    final rateText = _rate.text.trim();
    final rateBp = parseRateBp(rateText);
    final rateInvalid = rateText.isNotEmpty && rateBp == null;
    final principal = ref.parseMoney(_amount.text, currency);
    final valid =
        _name.text.trim().isNotEmpty &&
        principal != null &&
        rateBp != null &&
        account != null;
    // The note shows only when there is no Account at all to charge.
    final noAccounts = accounts.isEmpty;
    // The Day's Rate, as Add Expense shows it: an amount in another currency
    // than the user's is converted, and the user can type a rate.
    final firstDue = CalendarDay.of(_firstDue);
    final needsRate = home != null && currency != home;
    final lookup = needsRate
        ? ref.watch(dayRateProvider((from: currency, to: home, day: firstDue)))
        : null;
    final typed = _typedFor == '$currency@$firstDue' ? _typedRate : null;
    final shownRate = !needsRate
        ? null
        : typed != null
        ? DayRate(typed, home, RateKind.manual)
        : lookup?.value;
    final rateField = TextFormField(
        key: const Key('installmentRate'),
        controller: _rate,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textDirection: TextDirection.ltr,
        textAlign: numberAlign(context),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          suffixText: '%',
          hintText: ref.digits('0'),
          errorText: null,
        ),
      );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('closeInstallment'),
          tooltip: context.tr('close'),
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(context.tr('newInstallmentPlan')),
      ),
      body: Column(
        children: [
          Expanded(
            child: BottomFade(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CaptionedField(
                      caption: context.tr('name'),
                      child: TextFormField(
                        key: const Key('installmentName'),
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: context.tr('newInstallmentNameHint'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    // The amount first, huge, with its currency pill, as Add
                    // Expense (docs/design/theme.md).
                    HeroAmountField(
                      key: const Key('installmentPrincipal'),
                      controller: _amount,
                      currency: currency,
                      currencyKey: const Key('currencyPill'),
                      onCurrency: () => _pickCurrency(currency),
                      hintText: ref.digits('0'),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 18),
                    CaptionedField(
                      caption: context.tr('rateAsQuoted'),
                      errorText: rateInvalid
                          ? context.tr('rateInvalid400')
                          : null,
                      child: SizedBox(width: 140, child: rateField),
                    ),
                    const SizedBox(height: 18),
                    CaptionedField(
                      caption: context.tr('financingMethod'),
                      child: SegmentedControl<FinancingMethod>(
                        key: const Key('rateType'),
                        options: [
                          SegmentedOption(
                            FinancingMethod.flat,
                            context.tr('rateFlat'),
                          ),
                          SegmentedOption(
                            FinancingMethod.reducing,
                            context.tr('rateReducing'),
                          ),
                          SegmentedOption(
                            FinancingMethod.upfrontCommission,
                            context.tr('methodUpfront'),
                          ),
                          SegmentedOption(
                            FinancingMethod.financedCommission,
                            context.tr('methodFinanced'),
                          ),
                        ],
                        selected: _method,
                        onChanged: (t) => setState(() => _method = t),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SectionCaption(context.tr('period')),
                    ChipRow(
                      inset: 20,
                      children: [
                        for (final m in installmentDurations)
                          ChoiceChip(
                            key: Key('period.$m'),
                            label: Text(
                              context.plural('monthsCount', m),
                            ),
                            selected: _months == m,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _months = m),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    CaptionedField(
                      caption: context.tr('rateBasis'),
                      child: SegmentedControl<RateBasis>(
                        key: const Key('rateBasis'),
                        options: [
                          SegmentedOption(
                            RateBasis.annual,
                            context.tr('basisAnnual'),
                          ),
                          SegmentedOption(
                            RateBasis.monthly,
                            context.tr('basisMonthly'),
                          ),
                        ],
                        selected: _basis,
                        onChanged: (b) => setState(() => _basis = b),
                      ),
                    ),
                    const SizedBox(height: 18),
                    CaptionedField(
                      caption: context.tr('firstDue'),
                      child: Semantics(
                        button: true,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            key: const Key('installmentFirstDue'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: _pickDate,
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 52),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              alignment: AlignmentDirectional.centerStart,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: scheme.outline),
                              ),
                              child: Text(
                                formatDay(
                                  _firstDue,
                                  locale,
                                  arabicIndicDigits: ref.arabicIndic,
                                ),
                                style: theme.textTheme.bodyLarge,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    AccountFieldRow(
                      key: const Key('chargedToField'),
                      caption: context.tr('chargedTo'),
                      icon: account == null
                          ? Icons.account_balance_wallet_outlined
                          : accountIcon(account.type),
                      name: account == null
                          ? context.tr('account')
                          : _chargedLabel(context, account),
                      balance: account == null
                          ? null
                          : (accounts
                                    .where(
                                      (b) => b.account.id == account.id,
                                    )
                                    .firstOrNull
                                    ?.balance),
                      owed: account?.type == AccountType.creditCard,
                      onTap: _pickAccount,
                    ),
                    if (noAccounts)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          context.tr('installmentNoAccounts'),
                          style: theme.textTheme.bodySmall!.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    if (needsRate) ...[
                      const SizedBox(height: 8),
                      InsetGroupedRows(
                        children: [
                          // The Day's Rate, the same row and dialog as Add
                          // Expense (ADR 0017).
                          DayRateTile(
                            currency: currency,
                            home: home,
                            loading: lookup!.isLoading && typed == null,
                            amount: principal,
                            rate: shownRate,
                            onTap: () => _typeRate(currency, home),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),
                    if (valid)
                      InstallmentPreviewCard(
                        principal: principal,
                        rateBp: rateBp,
                        method: _method,
                        months: _months,
                        firstDue: CalendarDay.of(_firstDue),
                      )
                    else
                      const InstallmentPreviewPlaceholder(),
                    const SizedBox(height: kBottomFade + 16),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: PillButton(
                key: const Key('saveInstallmentPlan'),
                label: context.tr('addInstallmentPlan'),
                onPressed: valid && !_saving
                    ? () => _save(currency, rateBp)
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// "Visa ••4521" for a Credit Card with a last 4, else its name.
  String _chargedLabel(BuildContext context, Account account) {
    final name = accountPickerName(context, account);
    final last4 = account.last4;
    if (account.type != AccountType.creditCard || last4 == null) return name;
    return '$name $ltrIsolateStart••${ref.digits(last4)}$ltrIsolateEnd';
  }
}
