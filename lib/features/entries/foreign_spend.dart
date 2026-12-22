import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/number_marks.dart';
import '../../core/widgets/amount_restyler.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/widgets.dart';
import '../../data/database.dart';
import '../../domain/money.dart';
import '../../domain/rate.dart';
import '../accounts/account_display.dart';
import 'entries_providers.dart';
import 'rate_dialog.dart';

/// What the user typed on a [ForeignSpendCard]. The form owns it, so it is
/// kept while the card comes and goes.
class ForeignSpend {
  final _rates = <DayRateKey, Rate>{};
  final _fees = <String, TextEditingController>{};

  /// The fee typed in [currency]: one field each, so a fee typed in EGP is
  /// never read as USD after another Account is picked.
  TextEditingController fee(String currency) =>
      _fees[currency] ??= TextEditingController();

  Money? feeAmount(WidgetRef ref, String currency) =>
      ref.parseMoney(fee(currency).text, currency);

  bool feeValid(WidgetRef ref, String currency) =>
      fee(currency).text.trim().isEmpty || feeAmount(ref, currency) != null;

  void typeRate(DayRateKey key, Rate rate) => _rates[key] = rate;

  /// The rate the user typed for [key]: for no other currency, Account's
  /// currency or day.
  DayRate? typed(DayRateKey key) => switch (_rates[key]) {
    final rate? => DayRate(rate, key.to, RateKind.manual),
    null => null,
  };

  /// The rate for [key]: the typed one, else the one looked up, if any.
  DayRate? watchRate(WidgetRef ref, DayRateKey key) =>
      typed(key) ?? ref.watch(dayRateProvider(key)).value;

  /// What the Save pill says: what the Account is charged, when that is
  /// another amount than the one typed (docs/design/theme.md).
  String saveLabel(BuildContext context, WidgetRef ref, Money? charged) =>
      charged == null
      ? context.tr('save')
      : context.tr(
          feeAmount(ref, charged.currency) == null
              ? 'saveCharged'
              : 'saveChargedFee',
          args: [
            moneyLine(
              charged,
              Localizations.localeOf(context).toLanguageTag(),
              arabicIndic: ref.arabicIndic,
              marks: ref.marks,
            ),
          ],
        );

  void dispose() {
    for (final c in _fees.values) {
      c.dispose();
    }
  }
}

/// How a payment in another currency than its Account's is charged (ADR 0025,
/// canvas ForeignSpend): what the Account pays at the Day's Rate, "Type a
/// rate", and the optional foreign transaction fee.
class ForeignSpendCard extends ConsumerWidget {
  const ForeignSpendCard({
    super.key,
    required this.spend,
    required this.amount,
    required this.rateKey,
    required this.account,
    required this.onChanged,
    this.stored,
    this.showFee = true,
  });

  final ForeignSpend spend;

  /// What is really paid; null until it is typed.
  final Money? amount;

  /// From the amount's currency to the Account's, on the Paid Date.
  final DayRateKey rateKey;
  final Account account;
  final VoidCallback onChanged;

  /// The rate a saved Entry kept: it is never looked up again (ADR 0004).
  final DayRate? stored;
  final bool showFee;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall!.copyWith(
      fontSize: 13,
      color: scheme.onSurfaceVariant,
    );
    final kept = spend.typed(rateKey) ?? stored;
    final lookup = kept == null ? ref.watch(dayRateProvider(rateKey)) : null;
    final rate = kept ?? lookup?.value;
    final amount = this.amount;
    final charged = rate == null || amount == null
        ? null
        : rate.rate.convert(amount, rateKey.to);
    return Container(
      key: const Key('foreignSpend'),
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(accountIcon(account.type), size: 20, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr(
                    'accountIsIn',
                    args: [
                      isolate(accountWithCard(context, ref, account)),
                      rateKey.to,
                    ],
                  ),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              if (charged != null) ...[
                const SizedBox(width: 10),
                OneLineMoney(
                  charged,
                  style: theme.textTheme.bodyMedium!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  lookup != null && lookup.isLoading
                      ? context.tr('rateLoading')
                      : rate == null
                      ? context.tr('rateMissing')
                      : [
                          '${context.tr('dayRate')} · '
                              '${rateLine(rateKey.from, rate.rate, rateKey.to, digits: ref.digits)}',
                          if (rate.kind == RateKind.stale)
                            context.tr('rateStale'),
                          if (rate.kind == RateKind.manual)
                            context.tr('rateTyped'),
                        ].join('\n'),
                  style: muted,
                ),
              ),
              TextButton(
                key: const Key('foreignRate'),
                onPressed: () async {
                  final typed = await showRateDialog(
                    context,
                    currency: rateKey.from,
                    home: rateKey.to,
                  );
                  if (typed == null) return;
                  spend.typeRate(rateKey, typed);
                  onChanged();
                },
                child: Text(context.tr('typeARate')),
              ),
            ],
          ),
          if (showFee)
            ForeignFeeField(
              spend: spend,
              currency: rateKey.to,
              onChanged: onChanged,
            ),
        ],
      ),
    );
  }
}

/// The optional foreign transaction fee, in the Account's [currency].
class ForeignFeeField extends ConsumerWidget {
  const ForeignFeeField({
    super.key,
    required this.spend,
    required this.currency,
    required this.onChanged,
    this.noteKey = 'foreignFeeNote',
  });

  final ForeignSpend spend;
  final String currency;
  final VoidCallback onChanged;

  /// The translation of the line that says how the fee is saved.
  final String noteKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final controller = spend.fee(currency);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CaptionedField(
          caption: context.tr('foreignFeeOptional'),
          child: AmountRestyler(
            // A field of its own per currency, like its text.
            key: ValueKey('foreignFee.$currency'),
            controller: controller,
            currency: currency,
            onRestyled: onChanged,
            child: TextFormField(
              key: const Key('foreignFee'),
              controller: controller,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              onChanged: (_) => onChanged(),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [ref.moneyFormatter(currency)],
              textDirection: TextDirection.ltr,
              textAlign: numberAlign(context),
              decoration: InputDecoration(
                prefixText: '$currency ',
                hintText: ref.digits('0'),
              ),
              validator: (_) => spend.feeValid(ref, currency)
                  ? null
                  : context.tr('amountInvalid'),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.tr(noteKey),
          style: theme.textTheme.bodySmall!.copyWith(
            fontSize: 13,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
