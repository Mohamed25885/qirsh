import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/theme.dart';
import '../../core/widgets/account_field_row.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/big_money.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/day_field.dart';
import '../../core/widgets/delete_button.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/projected_bar.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/true_cost_card.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/installment.dart';
import '../../domain/installment_fee.dart';
import '../../domain/installment_plan.dart';
import '../../domain/money.dart';
import '../../domain/obligation.dart';
import '../accounts/account_display.dart';
import '../entries/entries_providers.dart';
import '../entries/foreign_spend.dart';
import '../entries/rate_dialog.dart';
import 'installment_widgets.dart';
import 'installments_providers.dart';

/// One Installment Plan (canvas Installment; ADR 0038): what is still owed,
/// the True Cost, its terms and its Installments with what has been paid.
class InstallmentPlanScreen extends ConsumerStatefulWidget {
  const InstallmentPlanScreen({super.key, required this.planId});

  final String planId;

  @override
  ConsumerState<InstallmentPlanScreen> createState() =>
      _InstallmentPlanScreenState();
}

class _InstallmentPlanScreenState
    extends ConsumerState<InstallmentPlanScreen> {
  bool _showAll = false;

  Future<void> _delete(InstallmentPlan plan) async {
    final ok = await showConfirmDialog(
      context,
      title: context.tr('deleteConfirm', args: [isolate(plan.name)]),
      message: context.tr('deletePlanBody'),
    );
    if (!ok || !mounted) return;
    final deleted = await saveOrShowError(
      context,
      () => ref.read(installmentsRepositoryProvider).deletePlan(plan.id),
    );
    if (deleted && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final plan = ref.watch(installmentPlanProvider(widget.planId));
    final accounts = ref.watch(balancesProvider).value ?? const [];
    if (plan == null) {
      return Scaffold(appBar: AppBar());
    }
    final payments = ref.watch(planPaymentsProvider(plan.id));
    final lines = installmentLines(plan, payments);
    final schedule = plan.schedule;
    final account = accounts
        .where((b) => b.account.id == plan.accountId)
        .firstOrNull
        ?.account;
    final cardDueDay = account?.dueDay;
    final fees = ref.watch(planFeesProvider(plan.id));
    final feePayments = ref.watch(planFeePaymentsProvider(plan.id));
    final charges = planCharges(
      plan: plan,
      fees: fees,
      cardDueDay: cardDueDay,
      payments: feePayments,
    );
    final installments = [
      for (final o in planObligations(
        plan: plan,
        cardDueDay: cardDueDay,
        payments: payments,
      ))
        if (o.kind == ObligationKind.principal) o,
    ];
    final today = CalendarDay.of(ref.read(clockProvider)());
    // Still owed is every outstanding obligation, each counted once: the
    // principal Installments' remaining plus the fees and commission.
    final owed = planOwed(plan: plan, lines: lines, feeObligations: charges);
    // Everything the plan costs: the schedule's total already holds its own
    // commission, so only the added fees join it.
    final total = Money(
      schedule.total.minorUnits +
          charges
              .where((o) => o.feeId != null)
              .fold(0, (sum, o) => sum + o.amount.minorUnits),
      plan.currency,
    );
    final cost = planTrueCost(plan, cardDueDay: cardDueDay);
    final left = lines.where((l) => l.state != InstallmentState.paid).length;
    final paidFraction = total.minorUnits <= 0
        ? 0.0
        : 1 - owed.minorUnits / total.minorUnits;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String money(Money m) => moneyShortLine(
      m,
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    final accountLabel = account == null
        ? context.tr('account')
        : accountWithCard(context, ref, account);
    final firstDue = DateTime(
      plan.firstDue.year,
      plan.firstDue.month,
      plan.firstDue.day,
    );
    final shown = _showAll ? lines : lines.take(5).toList();
    final percent = percentText(cost.nominalPercent);
    final quoteType = financingMethodLabel(context, plan.method);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(isolate(plan.name)),
            Text(
              '${context.tr('installmentPlan')} · $accountLabel',
              style: theme.textTheme.bodySmall!.copyWith(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [DeleteBinButton(onPressed: () => _delete(plan))],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr('stillOwed').toUpperCase(),
                  style: theme.textTheme.labelSmall!.copyWith(
                    fontSize: 11,
                    letterSpacing:
                        Localizations.localeOf(context).languageCode == 'ar'
                        ? 0
                        : 1.3,
                    fontWeight:
                        Localizations.localeOf(context).languageCode == 'ar'
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: BigMoney(
                    key: const Key('stillOwed'),
                    owed,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'ofTotalLeft',
                    args: [
                      money(total),
                      ref.digits('$left'),
                      ref.digits('${plan.months}'),
                    ],
                  ),
                  style: theme.textTheme.bodyMedium!.copyWith(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                ProjectedBar(
                  key: const Key('planBar'),
                  confirmed: paidFraction,
                  projected: 0,
                  height: 8,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: TrueCostCard(
              percent: percent,
              suffix: context.tr('aYear'),
              explanation: trueCostExplanation(
                context,
                ref,
                principal: plan.principal,
                rateBp: plan.rateBp,
                method: plan.method,
                basis: plan.rateBasis,
              ),
              notes: [
                context.tr('interestAmount', args: [money(schedule.interest)]),
                context.tr('totalAmount', args: [money(total)]),
                // The effective annual cost, shown only when it differs from
                // the nominal headline (ADR 0038, #104).
                if (cost.effectivePercent != cost.nominalPercent)
                  context.tr(
                    'effectiveCost',
                    args: [percentText(cost.effectivePercent)],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: InsetGroupedRows(
              children: [
                ValueRow(
                  label: context.tr('principal'),
                  value: money(plan.principal),
                ),
                ValueRow(
                  label: context.tr('rateLabel'),
                  value: context.tr(
                    'rateOfType',
                    args: ['${formatRateBp(plan.rateBp)}%', quoteType],
                  ),
                ),
                ValueRow(
                  label: context.tr('period'),
                  value: context.tr(
                    'periodFrom',
                    args: [
                      ref.digits('${plan.months}'),
                      formatShortDay(
                        firstDue,
                        locale,
                        arabicIndicDigits: ref.arabicIndic,
                      ),
                    ],
                  ),
                ),
                ValueRow(
                  label: context.tr('eachInstallment'),
                  value: money(schedule.each),
                ),
              ],
            ),
          ),
          SectionCaption(context.tr('installments')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: InsetGroupedRows(
              children: [
                for (final line in shown)
                  _InstallmentRow(
                    line: line,
                    obligation: installments[line.index],
                    today: today,
                    plan: plan,
                    accounts: accounts,
                    onPay: () => showPayInstallmentSheet(
                      context,
                      plan: plan,
                      line: line,
                    ),
                  ),
              ],
            ),
          ),
          if (lines.length > 5 && !_showAll)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: TextButton(
                  key: const Key('showAllInstallments'),
                  onPressed: () => setState(() => _showAll = true),
                  child: Text(
                    context.tr(
                      'showAllInstallments',
                      args: [ref.digits('${lines.length}')],
                    ),
                  ),
                ),
              ),
            ),
          if (charges.isNotEmpty) ...[
            SectionCaption(context.tr('feesAndCommission')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: InsetGroupedRows(
                children: [
                  for (final (i, o) in charges.indexed)
                    _FeeRow(
                      key: Key('feeObligation.$i'),
                      obligation: o,
                      today: today,
                      onPay: () => showPayFeeSheet(
                        context,
                        plan: plan,
                        obligation: o,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Visa ••4521" for a Credit Card with a last 4, else the Account's name.
class _InstallmentRow extends ConsumerWidget {
  const _InstallmentRow({
    required this.line,
    required this.obligation,
    required this.today,
    required this.plan,
    required this.accounts,
    required this.onPay,
  });

  final InstallmentLine line;

  /// The same Installment with its posting and due dates (ADR 0040).
  final PaymentObligation obligation;
  final CalendarDay today;
  final InstallmentPlan plan;
  final List<AccountBalance> accounts;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final muted = theme.textTheme.bodySmall!.copyWith(
      fontSize: 13,
      color: scheme.onSurfaceVariant,
    );
    String money(Money m) => moneyShortLine(
      m,
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    final due = obligation.effectiveDueDate;
    final date = formatDay(
      DateTime(due.year, due.month, due.day),
      locale,
      arabicIndicDigits: ref.arabicIndic,
    );
    final payments = [
      for (final p in ref.watch(planPaymentsProvider(plan.id)))
        if (p.installmentIndex == line.index) p,
    ];
    // Who paid what, when an Installment was paid from another Account or
    // in part: "EGP 2,000 paid from CIB".
    String? paidNote;
    if (line.state == InstallmentState.partial && payments.isNotEmpty) {
      final p = payments.last;
      final account = accounts
          .where((b) => b.account.id == p.accountId)
          .firstOrNull;
      final from = p.accountId == null
          ? context.tr('external')
          : account == null
          ? context.tr('account')
          : accountPickerName(context, account.account);
      paidNote = context.tr(
        'paidFrom',
        args: [money(p.amount), isolate(from)],
      );
    }
    final overdue = paymentStatus(obligation, today) == PaymentStatus.overdue;
    return InkWell(
      key: Key('installment.${line.index}'),
      onTap: line.state == InstallmentState.paid ? null : onPay,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 22,
              child: Text(
                ref.digits('${line.index + 1}'),
                style: muted,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(date, style: theme.textTheme.bodyLarge),
                  if (paidNote != null) ...[
                    const SizedBox(height: 2),
                    Text(paidNote, style: muted),
                  ],
                  if (line.state == InstallmentState.partial) ...[
                    const SizedBox(height: 6),
                    InkWell(
                      key: Key('payRest.${line.index}'),
                      onTap: onPay,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          context.tr('payTheRest'),
                          style: theme.textTheme.bodySmall!.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                OneLineMoney(
                  line.amount,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 2),
                if (line.state == InstallmentState.partial)
                  Text(
                    '${money(line.remaining)} ${context.tr('owed')}',
                    style: theme.textTheme.bodySmall!.copyWith(
                      fontSize: 13,
                      color: scheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (line.state != InstallmentState.partial || overdue)
                  _StatusText(obligation, today),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks how much of Installment [line] of [plan] to pay and from which
/// Account (External allowed), then records the payment (ADR 0038).
Future<void> showPayInstallmentSheet(
  BuildContext context, {
  required InstallmentPlan plan,
  required InstallmentLine line,
}) => showQirshSheet<void>(
  context,
  title: context.tr('payInstallment'),
  builder: (_) => _PayInstallmentSheet(plan: plan, line: line),
);

class _PayInstallmentSheet extends ConsumerStatefulWidget {
  const _PayInstallmentSheet({required this.plan, required this.line});

  final InstallmentPlan plan;
  final InstallmentLine line;

  @override
  ConsumerState<_PayInstallmentSheet> createState() =>
      _PayInstallmentSheetState();
}

class _PayInstallmentSheetState extends ConsumerState<_PayInstallmentSheet> {
  late final _amount = TextEditingController(
    text: ref.amountText(widget.line.remaining),
  );

  /// The Account the payment comes from; null is External. Starts on the
  /// plan's charged Account while it exists.
  String? _accountId;
  bool _picked = false;
  bool _saving = false;
  final _foreign = ForeignSpend();
  late final _today = CalendarDay.of(ref.read(clockProvider)());

  /// The day the money left: its rate is that day's (ADR 0050).
  late var _paidOn = _today;

  @override
  void dispose() {
    _amount.dispose();
    _foreign.dispose();
    super.dispose();
  }

  Future<void> _pickAccount(List<AccountBalance> accounts) async {
    final entries = [
      for (final b in accounts)
        AccountSheetEntry(account: b.account, balance: b.balance),
    ];
    final picked = await showAccountSheet(
      context,
      entries: entries,
      selectedId: _accountId,
      includeExternal: true,
      externalSelected: _picked && _accountId == null,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _picked = true;
      _accountId = picked.isEmpty ? null : picked;
    });
  }

  Future<void> _pay(
    Money amount,
    DayRateKey? foreign,
    DayRateKey? home,
  ) async {
    if (_saving) return;
    setState(() => _saving = true);
    final paid = await saveOrShowError(
      context,
      () => ref
          .read(installmentsRepositoryProvider)
          .payInstallment(
            planId: widget.plan.id,
            index: widget.line.index,
            amount: amount,
            accountId: _accountId,
            paidDate: _paidOn,
            dayRate: home == null ? null : _foreign.typed(home),
            conversion: foreign == null ? null : _foreign.typed(foreign),
            fee: foreign == null ? null : _foreign.feeAmount(ref, foreign.to),
            feeTitle: context.tr('foreignFee'),
          ),
    );
    if (!mounted) return;
    if (paid) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accounts = ref.watch(balancesProvider).value ?? const [];
    final plan = widget.plan;
    final line = widget.line;
    // Default to the plan's charged Account, if it still exists.
    if (!_picked) {
      _accountId = accounts.any((b) => b.account.id == plan.accountId)
          ? plan.accountId
          : null;
    }
    final chosen = accounts
        .where((b) => b.account.id == _accountId)
        .firstOrNull;
    final currency = plan.currency;
    final amount = ref.parseMoney(_amount.text, currency);
    final remaining = line.remaining;
    final tooMuch =
        amount != null && amount.minorUnits > remaining.minorUnits;
    // Paid from an Account in another currency: converted, with the fee asked
    // for, as an Expense is (ADR 0025).
    final foreign = _foreignKey(currency, chosen?.account, _paidOn);
    final home = _homeKey(ref, currency, chosen?.account, _paidOn);
    final valid =
        amount != null && !tooMuch && _foreignReady(ref, _foreign, foreign, home);
    final locale = Localizations.localeOf(context).toLanguageTag();
    String money(Money m) => moneyShortLine(
      m,
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
      children: [
        const SizedBox(height: 4),
        Text(
          '${context.tr(
            'installmentNofM',
            args: [ref.digits('${line.index + 1}'), ref.digits('${plan.months}')],
          )} · ${money(remaining)} ${context.tr('owed')}',
          style: theme.textTheme.bodyMedium!.copyWith(
            fontSize: 14,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        CaptionedField(
          caption: context.tr('amountToPay'),
          errorText: tooMuch ? context.tr('amountInvalid') : null,
          child: TextFormField(
            key: const Key('payAmount'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [ref.moneyFormatter(currency)],
            textDirection: TextDirection.ltr,
            textAlign: numberAlign(context),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixText: '$currency  ',
              hintText: ref.digits('0'),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (chosen != null)
          AccountFieldRow(
            key: const Key('payAccount'),
            caption: context.tr('payFrom'),
            icon: accountIcon(chosen.account.type),
            name: accountWithCard(context, ref, chosen.account),
            balance: chosen.balance,
            owed: chosen.account.type.owesBelowZero,
            warn: chosen.account.type.warnsBelowZero(chosen.balance),
            onTap: () => _pickAccount(accounts),
          )
        else
          AccountFieldRow(
            key: const Key('payAccount'),
            caption: context.tr('payFrom'),
            icon: Icons.public,
            name: context.tr('external'),
            detail: context.tr('outsideAccounts'),
            onTap: () => _pickAccount(accounts),
          ),
        const SizedBox(height: 14),
        DayField(
          key: const Key('paidOn'),
          caption: context.tr('paidOn'),
          day: _paidOn,
          first: plan.start,
          last: _today,
          onPicked: (day) => setState(() => _paidOn = day),
        ),
        if (foreign != null)
          ForeignSpendCard(
            spend: _foreign,
            amount: amount,
            rateKey: foreign,
            account: chosen!.account,
            onChanged: () => setState(() {}),
          ),
        if (home != null)
          _HomeRate(
            spend: _foreign,
            rateKey: home,
            amount: foreign == null || amount == null
                ? amount
                : _foreign
                      .watchRate(ref, foreign)
                      ?.rate
                      .convert(amount, foreign.to),
            onChanged: () => setState(() {}),
          ),
        const SizedBox(height: 20),
        PillButton(
          key: const Key('payInstallment'),
          label: context.tr('pay'),
          onPressed: valid && !_saving ? () => _pay(amount, foreign, home) : null,
        ),
      ],
    );
  }
}

/// How a charge stands today, in a word (ADR 0040): Paid in green, Overdue in
/// amber, Due in the primary colour, Posted and Scheduled muted.
class _StatusText extends StatelessWidget {
  const _StatusText(this.obligation, this.today);

  final PaymentObligation obligation;
  final CalendarDay today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = paymentStatus(obligation, today);
    final (word, colour) = switch (status) {
      PaymentStatus.paid => ('installmentPaid', goodNewsText(scheme)),
      PaymentStatus.overdue => ('installmentOverdue', scheme.error),
      PaymentStatus.due => ('installmentDue', scheme.primary),
      PaymentStatus.posted => ('installmentPosted', scheme.onSurfaceVariant),
      PaymentStatus.scheduled => (
        'installmentScheduled',
        scheme.onSurfaceVariant,
      ),
      PaymentStatus.cancelled => (
        'installmentCancelled',
        scheme.onSurfaceVariant,
      ),
    };
    final urgent =
        status == PaymentStatus.overdue || status == PaymentStatus.due;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (status == PaymentStatus.paid) ...[
          Icon(Icons.check, size: 14, color: colour),
          const SizedBox(width: 4),
        ],
        Text(
          context.tr(word),
          style: theme.textTheme.bodySmall!.copyWith(
            fontSize: 13,
            color: colour,
            fontWeight: urgent ? FontWeight.w600 : null,
          ),
        ),
      ],
    );
  }
}

/// One fee or commission obligation as the plan screen lists it (ADR 0041):
/// its name, its posting and due dates, its derived status, what is paid and
/// what is left, and a Pay action.
class _FeeRow extends ConsumerWidget {
  const _FeeRow({
    super.key,
    required this.obligation,
    required this.today,
    required this.onPay,
  });

  final PaymentObligation obligation;
  final CalendarDay today;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final muted = theme.textTheme.bodySmall!.copyWith(
      fontSize: 13,
      color: scheme.onSurfaceVariant,
    );
    String money(Money m) => moneyShortLine(
      m,
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    String day(CalendarDay d) => formatDay(
      DateTime(d.year, d.month, d.day),
      locale,
      arabicIndicDigits: ref.arabicIndic,
    );
    final paid = obligation.isPaid;
    return InkWell(
      onTap: paid ? null : onPay,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isolate(
                      obligation.kind == ObligationKind.commission
                          ? context.tr('commission')
                          : (obligation.label ?? ''),
                    ),
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${context.tr('postedOn', args: [day(obligation.postingDate)])}'
                    ' · ${context.tr('dueOn', args: [day(obligation.effectiveDueDate)])}',
                    style: muted,
                  ),
                  if (!paid && obligation.paidMinorUnits > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${money(obligation.remaining)} ${context.tr('owed')}',
                      style: theme.textTheme.bodySmall!.copyWith(
                        fontSize: 13,
                        color: scheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                OneLineMoney(
                  obligation.amount,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 2),
                _StatusText(obligation, today),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks how much of a fee or commission obligation to pay and from which
/// Account (External allowed), then records the payment (ADR 0041).
Future<void> showPayFeeSheet(
  BuildContext context, {
  required InstallmentPlan plan,
  required PaymentObligation obligation,
}) => showQirshSheet<void>(
  context,
  title: context.tr('payFee'),
  builder: (_) => _PayFeeSheet(plan: plan, obligation: obligation),
);

class _PayFeeSheet extends ConsumerStatefulWidget {
  const _PayFeeSheet({required this.plan, required this.obligation});

  final InstallmentPlan plan;
  final PaymentObligation obligation;

  @override
  ConsumerState<_PayFeeSheet> createState() => _PayFeeSheetState();
}

class _PayFeeSheetState extends ConsumerState<_PayFeeSheet> {
  late final _amount = TextEditingController(
    text: ref.amountText(widget.obligation.remaining),
  );
  String? _accountId;
  bool _picked = false;
  bool _saving = false;
  final _foreign = ForeignSpend();
  late final _today = CalendarDay.of(ref.read(clockProvider)());

  /// The day the money left: its rate is that day's. A commission is charged
  /// as the plan starts (ADR 0050).
  late var _paidOn = switch (widget.plan.start) {
    final start?
        when widget.obligation.kind == ObligationKind.commission &&
            start < _today =>
      start,
    _ => _today,
  };

  @override
  void dispose() {
    _amount.dispose();
    _foreign.dispose();
    super.dispose();
  }

  Future<void> _pickAccount(List<AccountBalance> accounts) async {
    final entries = [
      for (final b in accounts)
        AccountSheetEntry(account: b.account, balance: b.balance),
    ];
    final picked = await showAccountSheet(
      context,
      entries: entries,
      selectedId: _accountId,
      includeExternal: true,
      externalSelected: _picked && _accountId == null,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _picked = true;
      _accountId = picked.isEmpty ? null : picked;
    });
  }

  Future<void> _pay(
    Money amount,
    DayRateKey? foreign,
    DayRateKey? home,
  ) async {
    if (_saving) return;
    setState(() => _saving = true);
    final paid = await saveOrShowError(
      context,
      () => ref
          .read(installmentsRepositoryProvider)
          .payFee(
            planId: widget.plan.id,
            feeId: widget.obligation.feeId,
            index: widget.obligation.index,
            amount: amount,
            accountId: _accountId,
            paidDate: _paidOn,
            dayRate: home == null ? null : _foreign.typed(home),
            conversion: foreign == null ? null : _foreign.typed(foreign),
            fee: foreign == null ? null : _foreign.feeAmount(ref, foreign.to),
            feeTitle: context.tr('foreignFee'),
          ),
    );
    if (!mounted) return;
    if (paid) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accounts = ref.watch(balancesProvider).value ?? const [];
    final plan = widget.plan;
    final obligation = widget.obligation;
    if (!_picked) {
      _accountId = accounts.any((b) => b.account.id == plan.accountId)
          ? plan.accountId
          : null;
    }
    final chosen = accounts
        .where((b) => b.account.id == _accountId)
        .firstOrNull;
    final currency = obligation.currency;
    final amount = ref.parseMoney(_amount.text, currency);
    final remaining = obligation.remaining;
    final tooMuch =
        amount != null && amount.minorUnits > remaining.minorUnits;
    // Paid from an Account in another currency: converted, with the fee asked
    // for, as an Expense is (ADR 0025).
    final foreign = _foreignKey(currency, chosen?.account, _paidOn);
    final home = _homeKey(ref, currency, chosen?.account, _paidOn);
    final valid =
        amount != null && !tooMuch && _foreignReady(ref, _foreign, foreign, home);
    final locale = Localizations.localeOf(context).toLanguageTag();
    String money(Money m) => moneyShortLine(
      m,
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
      children: [
        const SizedBox(height: 4),
        Text(
          '${isolate(obligation.label ?? '')} · ${money(remaining)} ${context.tr('owed')}',
          style: theme.textTheme.bodyMedium!.copyWith(
            fontSize: 14,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        CaptionedField(
          caption: context.tr('amountToPay'),
          errorText: tooMuch ? context.tr('amountInvalid') : null,
          child: TextFormField(
            key: const Key('payFeeAmount'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [ref.moneyFormatter(currency)],
            textDirection: TextDirection.ltr,
            textAlign: numberAlign(context),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixText: '$currency  ',
              hintText: ref.digits('0'),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (chosen != null)
          AccountFieldRow(
            key: const Key('payFeeAccount'),
            caption: context.tr('payFrom'),
            icon: accountIcon(chosen.account.type),
            name: accountWithCard(context, ref, chosen.account),
            balance: chosen.balance,
            owed: chosen.account.type.owesBelowZero,
            warn: chosen.account.type.warnsBelowZero(chosen.balance),
            onTap: () => _pickAccount(accounts),
          )
        else
          AccountFieldRow(
            key: const Key('payFeeAccount'),
            caption: context.tr('payFrom'),
            icon: Icons.public,
            name: context.tr('external'),
            detail: context.tr('outsideAccounts'),
            onTap: () => _pickAccount(accounts),
          ),
        const SizedBox(height: 14),
        DayField(
          key: const Key('paidOn'),
          caption: context.tr('paidOn'),
          day: _paidOn,
          first: plan.start,
          last: _today,
          onPicked: (day) => setState(() => _paidOn = day),
        ),
        if (foreign != null)
          ForeignSpendCard(
            spend: _foreign,
            amount: amount,
            rateKey: foreign,
            account: chosen!.account,
            onChanged: () => setState(() {}),
          ),
        if (home != null)
          _HomeRate(
            spend: _foreign,
            rateKey: home,
            amount: foreign == null || amount == null
                ? amount
                : _foreign
                      .watchRate(ref, foreign)
                      ?.rate
                      .convert(amount, foreign.to),
            onChanged: () => setState(() {}),
          ),
        const SizedBox(height: 20),
        PillButton(
          key: const Key('payFee'),
          label: context.tr('pay'),
          onPressed: valid && !_saving ? () => _pay(amount, foreign, home) : null,
        ),
      ],
    );
  }
}

/// The conversion a payment in [currency] on [day] needs to come from [account];
/// null when that is in the same currency, or External.
DayRateKey? _foreignKey(
  String currency,
  Account? account,
  CalendarDay day,
) =>
    account == null || account.currency == currency
    ? null
    : (from: currency, to: account.currency, day: day);

/// The Day's Rate into the Default Currency that a payment from [account]
/// also needs; null when the Account or the plan is in it already.
DayRateKey? _homeKey(
  WidgetRef ref,
  String currency,
  Account? account,
  CalendarDay day,
) {
  final home = ref.watch(settingsProvider).value?.defaultCurrency;
  return account == null ||
          home == null ||
          account.currency == home ||
          currency == home
      ? null
      : (from: account.currency, to: home, day: day);
}

/// Whether [spend] has the rates a payment needs and no unreadable fee.
bool _foreignReady(
  WidgetRef ref,
  ForeignSpend spend,
  DayRateKey? foreign,
  DayRateKey? home,
) =>
    (home == null || spend.watchRate(ref, home) != null) &&
    (foreign == null ||
        spend.watchRate(ref, foreign) != null &&
            spend.feeValid(ref, foreign.to));

/// The Day's Rate row of a pay sheet, for a payment that counts in the
/// Default Currency at a rate.
class _HomeRate extends ConsumerWidget {
  const _HomeRate({
    required this.spend,
    required this.rateKey,
    required this.amount,
    required this.onChanged,
  });

  final ForeignSpend spend;
  final DayRateKey rateKey;
  final Money? amount;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rate = spend.watchRate(ref, rateKey);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: InsetGroupedRows(
        children: [
          DayRateTile(
            currency: rateKey.from,
            home: rateKey.to,
            loading:
                rate == null && ref.watch(dayRateProvider(rateKey)).isLoading,
            amount: amount,
            rate: rate,
            onTap: () async {
              final typed = await showRateDialog(
                context,
                currency: rateKey.from,
                home: rateKey.to,
              );
              if (typed == null) return;
              spend.typeRate(rateKey, typed);
              onChanged();
            },
          ),
        ],
      ),
    );
  }
}
