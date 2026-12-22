import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/motion.dart';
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
import '../../core/widgets/rows.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/exchange_rate_snapshot.dart';
import '../../domain/installment.dart';
import '../../domain/installment_plan.dart';
import '../../domain/money.dart';
import '../../domain/obligation.dart';
import '../../domain/rate.dart';
import '../accounts/account_display.dart';
import '../entries/entries_providers.dart';
import '../entries/foreign_spend.dart';
import '../entries/rate_dialog.dart';
import 'installment_plan_screen.dart';
import 'installment_widgets.dart';

/// The New Installment Plan form (canvas InstallmentNew, InstallmentZero,
/// InstallmentBad; ADR 0038, corrected for #110): the purchase amount and its
/// currency, the financing method and the rate basis it allows, the rate as
/// quoted, the period, when the first principal is posted, and the Account
/// charged. A purchase in another currency than the Account is converted at an
/// exchange rate kept as a snapshot (ADR 0039), and a commission is shown as
/// its own section.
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
  int _months = installmentDurations.first;
  String? _accountId;

  /// The original purchase currency the user picked; null until they do, when
  /// it is the Default Currency (#110).
  String? _purchaseCurrency;

  /// A rate the user typed (ADR 0017), and the pair and day it was typed for:
  /// it stops applying when any of them changes.
  Rate? _typedRate;
  String? _typedFor;

  bool _initialised = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    _initialised = true;
    final now = ref.read(clockProvider)();
    _requestDate = CalendarDay.of(now);
  }

  /// When the plan was requested: today. It drives the NBE posting policy
  /// (#110).
  CalendarDay _requestDate = CalendarDay(2000, 1, 1);

  @override
  void dispose() {
    _foreign.dispose();
    _name.dispose();
    _amount.dispose();
    _rate.dispose();
    super.dispose();
  }

  /// The Account the plan is charged to: the picked one while it exists,
  /// else the Default Currency's default Cash Wallet, else the first.
  Account? _chargedAccount(List<AccountBalance> accounts, String? home) {
    final picked = accounts.where((b) => b.account.id == _accountId).firstOrNull;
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

  /// The schedule policy the form builds: the NBE preset for a commission
  /// method (so the commission's posting and due dates are real), else the
  /// simple policy (#110). NBE is data, never an engine branch.
  SchedulePolicy get _policy => switch (_method) {
    FinancingMethod.upfrontCommission ||
    FinancingMethod.financedCommission => SchedulePolicy.nbe(
      requestDate: _requestDate,
    ),
    _ => SchedulePolicy.simple,
  };

  /// When the first principal Installment is posted (#110): the 1st of the
  /// month after the request month under the NBE preset, else the picked day.
  CalendarDay get _firstPosting =>
      _policy.kind == SchedulePolicyKind.nbe
      ? _requestDate.firstOfNextMonth
      : CalendarDay.of(_firstDue);

  late DateTime _firstDue = DateTime(
    _requestDate.year,
    _requestDate.month + 1,
    _requestDate.day,
  );

  Future<void> _pickDate() async {
    final picked = await showMotionDatePicker(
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

  /// Picks the original purchase currency the way Add Expense does: the
  /// currency pill opens the CurrencySheet. The purchase currency stays
  /// independent of the Account's (#110); picking the Account's own makes it
  /// a same-currency plan.
  Future<void> _pickPurchaseCurrency(String current) async {
    final code = await showCurrencySheet(context, selected: current);
    if (code == null || !mounted) return;
    setState(() {
      _purchaseCurrency = code;
      // A typed rate was for another pair.
      _typedRate = null;
      _typedFor = null;
    });
  }

  /// Types the exchange rate for a cross-currency purchase, as Add Expense
  /// does (ADR 0017); it is recorded as `manual` (#110).
  Future<void> _typeRate(String from, String to) async {
    final rate = await showRateDialog(context, currency: from, home: to);
    if (rate == null || !mounted) return;
    setState(() {
      _typedRate = rate;
      _typedFor = '$from>$to@$_requestDate';
    });
  }

  /// The bank's fee on a purchase in another currency (ADR 0025).
  final _foreign = ForeignSpend();

  Future<void> _save({
    required int rateBp,
    required Money? purchase,
    required Money? principal,
    required ExchangeRateSnapshot? snapshot,
  }) async {
    if (_saving) return;
    final name = _name.text.trim();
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
              firstDue: _firstPosting,
              accountId: accountId,
              policy: _policy,
              purchase: purchase,
              purchaseDate: purchase == null ? null : _requestDate,
              exchangeRate: snapshot,
              foreignFee: purchase == null
                  ? null
                  : _foreign.feeAmount(ref, principal.currency),
              foreignFeeLabel: context.tr('foreignFee'),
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
    final repaymentCurrency = account?.currency ?? home ?? 'EGP';
    // The original purchase currency is the user's own by default, and stays
    // put when the Account changes (#110).
    final purchaseCurrency =
        _purchaseCurrency ?? home ?? repaymentCurrency;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String money(Money m) => moneyShortLine(
      m,
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );

    final rateText = _rate.text.trim();
    final rateBp = parseRateBp(rateText);
    final rateInvalid = rateText.isNotEmpty && rateBp == null;

    // The original purchase amount the user typed.
    final purchase = ref.parseMoney(_amount.text, purchaseCurrency);
    // The exchange rate for a cross-currency purchase: the typed one, else
    // the fetched or cached one for the request day (#110).
    final crossCurrency = purchaseCurrency != repaymentCurrency;
    final lookup = crossCurrency
        ? ref.watch(
            dayRateProvider((
              from: purchaseCurrency,
              to: repaymentCurrency,
              day: _requestDate,
            )),
          )
        : null;
    final typed = _typedFor == '$purchaseCurrency>$repaymentCurrency@$_requestDate'
        ? _typedRate
        : null;
    final snapshot = !crossCurrency
        ? null
        : typed != null
        ? ExchangeRateSnapshot(
            rate: typed,
            kind: RateKind.manual,
            effectiveDate: _requestDate,
            recordedDate: _requestDate,
          )
        : lookup?.value == null
        ? null
        : ExchangeRateSnapshot(
            rate: lookup!.value!.rate,
            kind: lookup.value!.kind,
            effectiveDate: _requestDate,
            recordedDate: _requestDate,
          );
    // The repayment principal, always in the repayment currency (ADR 0039).
    final principal = !crossCurrency
        ? purchase
        : (purchase == null || snapshot == null)
        ? null
        : snapshot.convert(purchase, repaymentCurrency);

    final valid =
        _name.text.trim().isNotEmpty &&
        purchase != null &&
        principal != null &&
        rateBp != null &&
        account != null &&
        (!crossCurrency || _foreign.feeValid(ref, repaymentCurrency));

    // The commission, when the method charges one (#110): 8.45% of the
    // repayment principal under the NBE preset. The amount is independent of
    // whether a card is picked; only the due date needs the card.
    final needsCommission =
        _method == FinancingMethod.upfrontCommission ||
        _method == FinancingMethod.financedCommission;
    final previewSchedule = principal == null
        ? null
        : installmentScheduleFor(
            InstallmentTerms(
              principal: principal,
              method: _method,
              rateBp: rateBp ?? 0,
              rateBasis: _basis,
              months: _months,
            ),
          );
    final commissionAmount = needsCommission
        ? previewSchedule?.commission
        : null;
    final previewPlan = principal == null
        ? null
        : _previewPlan(principal: principal, rateBp: rateBp ?? 0);
    final obligations = previewPlan == null
        ? const <PaymentObligation>[]
        : planObligations(plan: previewPlan, cardDueDay: account?.dueDay);
    final commission = obligations
        .where((o) => o.kind == ObligationKind.commission)
        .firstOrNull;
    final firstPrincipal = obligations
        .where((o) => o.kind == ObligationKind.principal)
        .firstOrNull;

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
                    // The original purchase amount and currency, huge, with
                    // its currency pill, as Add Expense (docs/design/theme.md).
                    HeroAmountField(
                      key: const Key('installmentPrincipal'),
                      controller: _amount,
                      currency: purchaseCurrency,
                      currencyKey: const Key('currencyPill'),
                      onCurrency: () => _pickPurchaseCurrency(purchaseCurrency),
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
                      // A row of chips that scrolls sideways: four methods with
                      // long labels never fit a segmented control on a narrow
                      // phone (#110, docs/design/theme.md chip rows).
                      child: ChipRow(
                        inset: 20,
                        children: [
                          for (final m in FinancingMethod.values)
                            ChoiceChip(
                              key: Key('method.${m.name}'),
                              label: Text(financingMethodLabel(context, m)),
                              selected: _method == m,
                              showCheckmark: false,
                              onSelected: (_) => setState(() {
                                _method = m;
                                // The method decides the valid bases (#110).
                                _basis = defaultBasisFor(m);
                              }),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    // Only the bases the method allows, so a contradictory
                    // combination cannot be chosen (#110).
                    CaptionedField(
                      caption: context.tr('rateBasis'),
                      child: SegmentedControl<RateBasis>(
                        key: const Key('rateBasis'),
                        options: [
                          for (final b in rateBasesFor(_method))
                            SegmentedOption(b, rateBasisLabel(context, b)),
                        ],
                        selected: _basis,
                        onChanged: (b) => setState(() => _basis = b),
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
                            label: Text(context.plural('monthsCount', m)),
                            selected: _months == m,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _months = m),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // A simple plan picks when the first principal is posted;
                    // the NBE preset computes it (1st of the next month).
                    if (_policy.kind == SchedulePolicyKind.simple) ...[
                      CaptionedField(
                        caption: context.tr('firstPostingCaption'),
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
                    ],
                    AccountFieldRow(
                      key: const Key('chargedToField'),
                      caption: context.tr('chargedTo'),
                      icon: account == null
                          ? Icons.account_balance_wallet_outlined
                          : accountIcon(account.type),
                      name: account == null
                          ? context.tr('account')
                          : accountWithCard(context, ref, account),
                      balance: account == null
                          ? null
                          : (accounts
                                    .where((b) => b.account.id == account.id)
                                    .firstOrNull
                                    ?.balance),
                      owed: account?.type == AccountType.creditCard,
                      onTap: _pickAccount,
                    ),
                    if (accounts.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          context.tr('installmentNoAccounts'),
                          style: theme.textTheme.bodySmall!.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    const SizedBox(height: 18),
                    // The explicit conversion section, only when the purchase
                    // currency differs from the repayment currency (#110).
                    if (crossCurrency) ...[
                      SectionCaption(context.tr('purchaseCurrency')),
                      InsetGroupedRows(
                        children: [
                          ValueRow(
                            label: context.tr('purchaseAmount'),
                            value: purchase == null
                                ? '—'
                                : money(purchase),
                          ),
                          ValueRow(
                            label: context.tr('repaymentPrincipal'),
                            value: principal == null ? '—' : money(principal),
                          ),
                          NavRow(
                            key: const Key('conversionRate'),
                            title: context.tr('exchangeRate'),
                            subtitle: snapshot == null
                                ? context.tr('rateMissing')
                                : rateLine(
                                    purchaseCurrency,
                                    snapshot.rate,
                                    repaymentCurrency,
                                    digits: ref.digits,
                                  ),
                            onTap: () =>
                                _typeRate(purchaseCurrency, repaymentCurrency),
                          ),
                          ValueRow(
                            label: context.tr('rateSource'),
                            value: context.tr(
                              snapshot?.kind == RateKind.manual
                                  ? 'rateTyped'
                                  : snapshot?.kind == RateKind.stale
                                  ? 'rateStale'
                                  : 'rateFetched',
                            ),
                          ),
                          ValueRow(
                            label: context.tr('effectiveDate'),
                            value: formatDay(
                              DateTime(
                                _requestDate.year,
                                _requestDate.month,
                                _requestDate.day,
                              ),
                              locale,
                              arabicIndicDigits: ref.arabicIndic,
                            ),
                          ),
                          if (snapshot != null)
                            ValueRow(
                              label: context.tr('recordedDate'),
                              value: formatDay(
                                DateTime(
                                  snapshot.recordedDate.year,
                                  snapshot.recordedDate.month,
                                  snapshot.recordedDate.day,
                                ),
                                locale,
                                arabicIndicDigits: ref.arabicIndic,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ForeignFeeField(
                        spend: _foreign,
                        currency: repaymentCurrency,
                        noteKey: 'foreignFeePlanNote',
                        onChanged: () => setState(() {}),
                      ),
                      const SizedBox(height: 18),
                    ],
                    // The commission, as its own section (#110).
                    if (needsCommission && commissionAmount != null) ...[
                      SectionCaption(context.tr('commission')),
                      InsetGroupedRows(
                        children: [
                          ValueRow(
                            label: context.tr('commissionRate'),
                            value: '${formatRateBp(rateBp ?? 0)}% '
                                '${rateBasisLabel(context, RateBasis.oneTime)}',
                          ),
                          ValueRow(
                            label: context.tr('commissionBase'),
                            value: principal == null ? '—' : money(principal),
                          ),
                          ValueRow(
                            key: const Key('commissionAmount'),
                            label: context.tr('commissionAmount'),
                            value: money(commissionAmount),
                          ),
                          if (commission != null) ...[
                            ValueRow(
                              label: context.tr('postingDate'),
                              value: _day(commission.postingDate, locale),
                            ),
                            ValueRow(
                              label: context.tr('paymentDueDate'),
                              value: _day(commission.effectiveDueDate, locale),
                            ),
                          ],
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          // The note follows the method: an upfront commission is
                          // charged separately; a financed one is inside the
                          // installments (#110).
                          context.tr(
                            _method == FinancingMethod.upfrontCommission
                                ? 'commissionSeparateNote'
                                : 'commissionFinancedNote',
                          ),
                          style: theme.textTheme.bodySmall!.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    // When the first principal is posted and when it is due
                    // (#110) — two different dates.
                    if (firstPrincipal != null) ...[
                      SectionCaption(context.tr('firstPrincipal')),
                      InsetGroupedRows(
                        children: [
                          ValueRow(
                            key: const Key('firstPosting'),
                            label: context.tr('postingDate'),
                            value: _day(firstPrincipal.postingDate, locale),
                          ),
                          ValueRow(
                            key: const Key('firstDueDate'),
                            label: context.tr('paymentDueDate'),
                            value: _day(firstPrincipal.effectiveDueDate, locale),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                    ],
                    if (valid)
                      InstallmentPreviewCard(
                        plan: previewPlan!,
                        cardDueDay: account.dueDay,
                        purchase: crossCurrency ? purchase : null,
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
                    ? () => _save(
                        rateBp: rateBp,
                        purchase: crossCurrency ? purchase : null,
                        principal: principal,
                        snapshot: snapshot,
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _day(CalendarDay day, String locale) => formatDay(
    DateTime(day.year, day.month, day.day),
    locale,
    arabicIndicDigits: ref.arabicIndic,
  );

  /// A throwaway plan for working out the obligations a set of terms makes,
  /// so the form can preview the commission and the first dates (#110).
  InstallmentPlan _previewPlan({
    required Money principal,
    required int rateBp,
  }) => InstallmentPlan(
    id: 'preview',
    name: 'preview',
    principal: principal,
    rateBp: rateBp,
    method: _method,
    rateBasis: _basis,
    months: _months,
    firstDue: _firstPosting,
    accountId: _accountId ?? '',
    policy: _policy,
  );
}
