import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/number_marks.dart';
import '../../core/theme.dart';
import '../../domain/calendar_day.dart';
import '../../domain/installment.dart';
import '../../domain/money.dart';

/// The plain word for a plan's [method] (GLOSSARY, #110): Flat, Reducing,
/// Upfront Commission or Financed Commission.
String financingMethodLabel(BuildContext context, FinancingMethod method) =>
    context.tr(switch (method) {
      FinancingMethod.flat => 'rateFlat',
      FinancingMethod.reducing => 'rateReducing',
      FinancingMethod.upfrontCommission => 'methodUpfront',
      FinancingMethod.financedCommission => 'methodFinanced',
    });

/// The plain word for a [RateBasis] (#110): Annual, Monthly or One-time.
String rateBasisLabel(BuildContext context, RateBasis basis) =>
    context.tr(switch (basis) {
      RateBasis.annual => 'basisAnnual',
      RateBasis.monthly => 'basisMonthly',
      RateBasis.oneTime => 'basisOneTime',
    });

/// The quoted rate with its basis, in words: "18% a year", "1.5% a month",
/// "8.45% one-time" (#110).
String _quotedRate(BuildContext context, int rateBp, RateBasis basis) {
  final word = context.tr(switch (basis) {
    RateBasis.annual => 'aYear',
    RateBasis.monthly => 'aMonth',
    RateBasis.oneTime => 'oneTimeBasis',
  });
  return '${formatRateBp(rateBp)}% $word';
}

/// The True Cost card's explanation for a plan (canvas Installment): what the
/// quoted rate means in plain words, with the quoted rate in bold.
Widget trueCostExplanation(
  BuildContext context,
  WidgetRef ref, {
  required Money principal,
  required int rateBp,
  required FinancingMethod method,
  required RateBasis basis,
  required double trueCostPercent,
}) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  String money(Money m) => moneyShortLine(
    m,
    locale,
    arabicIndic: ref.arabicIndic,
    marks: ref.marks,
  );
  final quoted = rateBp == 0
      ? null
      : _quotedRate(context, rateBp, basis);
  if (rateBp == 0) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: context.tr('zeroExplain', args: [money(principal)])),
        ],
      ),
    );
  }
  final body = switch (method) {
    FinancingMethod.flat => context.tr('flatExplain', args: [money(principal)]),
    FinancingMethod.reducing => context.tr('reducingExplain'),
    FinancingMethod.upfrontCommission => context.tr('upfrontExplain'),
    FinancingMethod.financedCommission => context.tr('financedExplain'),
  };
  return Text.rich(
    TextSpan(
      children: [
        if (quoted != null)
          TextSpan(
            text: quoted,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        const TextSpan(text: ' '),
        TextSpan(text: body),
      ],
    ),
  );
}

/// The preview note under the Total and True Cost on the New Installment Plan
/// form: one muted line that says what the quoted rate means (#110).
String previewNote(
  BuildContext context, {
  required int rateBp,
  required FinancingMethod method,
  required RateBasis basis,
  String? zeroText,
}) {
  if (rateBp == 0) return zeroText ?? '';
  final quote = _quotedRate(context, rateBp, basis);
  return context.tr(
    switch (method) {
      FinancingMethod.flat => 'flatPreviewNote',
      FinancingMethod.reducing => 'reducingPreviewNote',
      FinancingMethod.upfrontCommission => 'upfrontPreviewNote',
      FinancingMethod.financedCommission => 'financedPreviewNote',
    },
    args: [quote],
  );
}

/// The navy PREVIEW card on the New Installment Plan form (canvas
/// InstallmentNew): each Installment, the total, the True Cost and the first
/// three dates. It keeps its colours in both themes.
class InstallmentPreviewCard extends ConsumerWidget {
  const InstallmentPreviewCard({
    super.key,
    required this.principal,
    required this.rateBp,
    required this.method,
    required this.months,
    required this.firstDue,
    this.rateBasis = RateBasis.annual,
    this.purchase,
    this.purchaseCurrency,
    this.commission,
  });

  final Money principal;
  final int rateBp;
  final FinancingMethod method;
  final RateBasis rateBasis;
  final int months;
  final CalendarDay firstDue;

  /// The original purchase, when it is in another currency than the repayment
  /// (#110); null for a same-currency plan.
  final Money? purchase;
  final String? purchaseCurrency;

  /// The commission, when the method charges one (#110).
  final Money? commission;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    String money(Money m) => moneyShortLine(
      m,
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    final schedule = installmentScheduleFor(
      InstallmentTerms(
        principal: principal,
        method: method,
        rateBp: rateBp,
        rateBasis: rateBasis,
        months: months,
      ),
    );
    final navy = QirshColours.navy02;
    final white = QirshColours.textOnDark;
    final caption = theme.textTheme.labelSmall!.copyWith(
      fontSize: 11,
      letterSpacing: arabic ? 0 : 1.3,
      fontWeight: arabic ? FontWeight.w600 : FontWeight.w500,
      color: navy,
    );
    final small = theme.textTheme.bodySmall!.copyWith(
      fontSize: 12,
      color: navy,
    );
    final shown = schedule.amounts.take(3).toList();
    final more = schedule.months - shown.length;
    final percent = schedule.trueCostPercent == 0
        ? '0%'
        : '${schedule.trueCostPercent.toStringAsFixed(1)}%';
    return Container(
      key: const Key('installmentPreview'),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: QirshColours.navy06,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('preview').toUpperCase(), style: caption),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  context.tr('eachInstallment'),
                  style: theme.textTheme.bodyMedium!.copyWith(
                    fontSize: 14,
                    color: white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    money(schedule.each),
                    key: const Key('previewEach'),
                    style: theme.textTheme.headlineMedium!.copyWith(
                      fontSize: 26,
                      fontWeight: FontWeight.w300,
                      color: white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 2,
            children: [
              Text(
                context.tr('totalAmount', args: [money(schedule.total)]),
                key: const Key('previewTotal'),
                style: theme.textTheme.bodySmall!.copyWith(
                  fontSize: 13,
                  color: navy,
                ),
              ),
              Text.rich(
                key: const Key('previewTrueCost'),
                TextSpan(
                  children: [
                    TextSpan(text: '${context.tr('trueCost')} '),
                    TextSpan(
                      text: '$ltrIsolateStart$percent$ltrIsolateEnd',
                      style: TextStyle(
                        color: white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(text: ' ${context.tr('aYear')}'),
                    // The effective annual cost, shown when it differs (#110).
                    if ((schedule.trueCostEffectivePercent -
                                schedule.trueCostPercent)
                            .abs() >=
                        0.05)
                      TextSpan(
                        text:
                            ' · ${context.tr('effectiveCost', args: ['${schedule.trueCostEffectivePercent.toStringAsFixed(1)}%'])}',
                      ),
                  ],
                ),
                style: theme.textTheme.bodySmall!.copyWith(
                  fontSize: 13,
                  color: navy,
                ),
              ),
            ],
          ),
          // What is owed in total: the installments' total plus an upfront
          // commission, and the interest the plan costs (#110).
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 2,
            children: [
              Text(
                context.tr(
                  'totalOwedLine',
                  args: [
                    money(
                      method == FinancingMethod.upfrontCommission &&
                              commission != null
                          ? Money(
                              schedule.total.minorUnits +
                                  commission!.minorUnits,
                              schedule.total.currency,
                            )
                          : schedule.total,
                    ),
                  ],
                ),
                key: const Key('previewOwed'),
                style: theme.textTheme.bodySmall!.copyWith(
                  fontSize: 13,
                  color: navy,
                ),
              ),
              if (schedule.interest.minorUnits > 0)
                Text(
                  context.tr(
                    'interestLine',
                    args: [money(schedule.interest)],
                  ),
                  key: const Key('previewInterest'),
                  style: theme.textTheme.bodySmall!.copyWith(
                    fontSize: 13,
                    color: navy,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          // The original purchase and the converted repayment principal, shown
          // separately for a cross-currency plan (#110).
          if (purchase != null && purchaseCurrency != null) ...[
            Text(
              context.tr(
                'purchaseAndRepayment',
                args: [money(purchase!), money(principal)],
              ),
              key: const Key('previewConversion'),
              style: small,
            ),
            const SizedBox(height: 4),
          ],
          // The commission, when the method charges one (#110). A financed
          // commission is inside the installments, so it is not "charged
          // separately".
          if (commission != null && commission!.minorUnits > 0) ...[
            Text(
              context.tr(
                method == FinancingMethod.upfrontCommission
                    ? 'commissionLine'
                    : 'commissionFinancedLine',
                args: [money(commission!)],
              ),
              key: const Key('previewCommission'),
              style: small,
            ),
            const SizedBox(height: 4),
          ],
          Text(
            previewNote(
              context,
              rateBp: rateBp,
              method: method,
              basis: rateBasis,
              zeroText: context.tr('zeroExplain', args: [money(principal)]),
            ),
            style: small,
          ),
          const SizedBox(height: 10),
          for (final (i, amount) in shown.indexed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: Color(0x22FFFFFF)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      formatDay(
                        DateTime(
                          installmentDueDate(firstDue, i).year,
                          installmentDueDate(firstDue, i).month,
                          installmentDueDate(firstDue, i).day,
                        ),
                        locale,
                        arabicIndicDigits: ref.arabicIndic,
                      ),
                      style: theme.textTheme.bodySmall!.copyWith(
                        fontSize: 13,
                        color: white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    money(amount),
                    style: theme.textTheme.bodySmall!.copyWith(
                      fontSize: 13,
                      color: white,
                    ),
                  ),
                ],
              ),
            ),
          if (more > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                context.tr('andMore', args: [ref.digits('$more')]),
                style: small,
              ),
            ),
        ],
      ),
    );
  }
}

/// The dashed placeholder shown instead of the preview when the terms are not
/// complete or not valid (canvas InstallmentBad).
class InstallmentPreviewPlaceholder extends StatelessWidget {
  const InstallmentPreviewPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const Key('installmentPreviewPlaceholder'),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: scheme.outlineVariant, width: 1.5),
      ),
      child: Text(
        context.tr('previewIncomplete'),
        style: Theme.of(context).textTheme.bodyMedium!.copyWith(
          fontSize: 14,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
