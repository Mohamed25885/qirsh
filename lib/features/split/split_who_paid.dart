import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/account_field_row.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/person.dart';
import '../../core/widgets/radio_option.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../domain/account.dart';
import '../../domain/bill_split.dart';
import '../../domain/money.dart';
import '../entries/entries_providers.dart';
import '../entries/foreign_spend.dart';
import '../entries/rate_dialog.dart';
import 'split_text.dart';

/// The Accounts the others' money can come into: nobody pays a friend onto
/// their Credit Card.
List<AccountBalance> paybackAccounts(List<AccountBalance> accounts) => [
  for (final b in accounts)
    if (b.account.type != AccountType.creditCard) b,
];

/// [split] with an Account for all that needs one: the one picked, if it is
/// still there, else the first in the bill's currency.
BillSplit withAccounts(BillSplit split, List<AccountBalance> accounts) {
  String? pick(List<AccountBalance> from, String? id) {
    if (from.any((b) => b.account.id == id)) return id;
    return (from
                .where((b) => b.account.currency == split.currency)
                .firstOrNull ??
            from.firstOrNull)
        ?.account
        .id;
  }

  final into = paybackAccounts(accounts);
  return split.copyWith(
    account: () => pick(accounts, split.account),
    into: {for (final id in split.owing) id: ?pick(into, split.into[id])},
  );
}

/// The rates saving [split] needs: from the bill's currency into each
/// Account's, and from the paying Account's into [home].
List<DayRateKey> splitRates(
  BillSplit split,
  List<AccountBalance> accounts,
  String home,
) {
  if (!split.saves) return const [];
  String? currencyOf(String? id) =>
      accounts.where((b) => b.account.id == id).firstOrNull?.account.currency;
  final paid = currencyOf(split.account);
  return {
    for (final to in {
      paid,
      for (final id in split.owing) currencyOf(split.into[id]),
    })
      if (to != null && to != split.currency)
        (from: split.currency, to: to, day: split.day),
    if (paid != null && paid != home && split.currency != home)
      (from: paid, to: home, day: split.day),
  }.toList();
}

/// Who paid the bill, with which Account, and where the others' money will
/// come in (ADR 0034).
class SplitWhoPaidStep extends ConsumerWidget {
  const SplitWhoPaidStep(
    this.split,
    this.onChanged, {
    super.key,
    required this.accounts,
    required this.rates,
    required this.foreign,
    required this.onRate,
  });

  /// With an Account for everyone: see [withAccounts].
  final BillSplit split;
  final ValueChanged<BillSplit> onChanged;
  final List<AccountBalance> accounts;
  final List<DayRateKey> rates;
  final ForeignSpend foreign;
  final VoidCallback onRate;

  Widget _field(
    BuildContext context, {
    required Key key,
    required String caption,
    required String? id,
    required List<AccountBalance> from,
    required ValueChanged<String> onPicked,
  }) {
    final chosen = from.where((b) => b.account.id == id).firstOrNull;
    return AccountFieldRow(
      key: key,
      caption: caption,
      icon: chosen == null
          ? Icons.account_balance_outlined
          : accountIcon(chosen.account.type),
      name: chosen == null
          ? context.tr('chooseAccount')
          : accountPickerName(context, chosen.account),
      balance: chosen?.balance,
      owed: chosen?.account.type.owesBelowZero ?? false,
      warn: chosen?.account.type.warnsBelowZero(chosen.balance) ?? false,
      onTap: () async {
        final picked = await showAccountSheet(
          context,
          entries: [
            for (final b in from)
              AccountSheetEntry(account: b.account, balance: b.balance),
          ],
          selectedId: id,
        );
        if (picked != null && picked.isNotEmpty && context.mounted) {
          onPicked(picked);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      fontSize: 13,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final say = SplitText(context, ref);
    final shares = split.shares;
    // Who paid a deposit of more than their share.
    final back = split.everyone
        .where((id) => shares.toPay(id).minorUnits < 0)
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCaption(context.tr('whoPaidTheBill')),
        RadioOption(
          key: const Key('iPaid'),
          title: context.tr('iPaid'),
          subtitle: context.tr('iPaidNote'),
          selected: split.iPaid,
          onTap: () => onChanged(split.copyWith(payer: splitMe)),
        ),
        const SizedBox(height: 8),
        RadioOption(
          key: const Key('someonePaid'),
          title: context.tr('someonePaid'),
          subtitle: context.tr('someonePaidNote'),
          selected: !split.iPaid,
          onTap: () {
            if (split.iPaid) {
              onChanged(split.copyWith(payer: split.people.first.id));
            }
          },
        ),
        if (!split.iPaid) ...[
          SectionCaption(context.tr('whoPaid')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in split.people)
                PersonChip(
                  key: Key('payer.${p.id}'),
                  id: p.id,
                  name: p.name,
                  selected: p.id == split.payer,
                  onTap: () => onChanged(split.copyWith(payer: p.id)),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        _field(
          context,
          key: const Key('paidWith'),
          caption: context.tr(split.iPaid ? 'paidBillWith' : 'paidShareWith'),
          id: split.account,
          from: accounts,
          onPicked: (id) => onChanged(split.copyWith(account: () => id)),
        ),
        if (back == splitMe || back != null && split.iPaid)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              context.tr(
                back == splitMe ? 'depositBackToYou' : 'depositBackToThem',
                namedArgs: {
                  'name': say.name(split, back!),
                  'amount': say.money(
                    -shares.toPay(back).minorUnits,
                    split.currency,
                  ),
                },
              ),
              style: muted,
            ),
          ),
        if (split.owing.isNotEmpty) ...[
          SectionCaption(context.tr('whereMoneyComesIn')),
          InsetGroupedRows(
            children: [
              for (final id in split.owing)
                Padding(
                  key: Key('owes.$id'),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        spacing: 12,
                        children: [
                          PersonAvatar(id: id, name: say.name(split, id)),
                          Expanded(
                            child: Text(
                              say.name(split, id),
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              say.money(
                                shares.toPay(id).minorUnits,
                                split.currency,
                              ),
                              textAlign: TextAlign.end,
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                        ],
                      ),
                      _field(
                        context,
                        key: Key('into.$id'),
                        caption: context.tr('moneyInto'),
                        id: split.into[id],
                        from: paybackAccounts(accounts),
                        onPicked: (to) => onChanged(
                          split.copyWith(into: {...split.into, id: to}),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(context.tr('paybacksWait'), style: muted),
        ],
        if (rates.isNotEmpty) ...[
          SectionCaption(context.tr('rates')),
          InsetGroupedRows(
            children: [
              for (final key in rates)
                DayRateTile(
                  key: Key('splitRate.${key.from}.${key.to}'),
                  currency: key.from,
                  home: key.to,
                  loading:
                      foreign.typed(key) == null &&
                      ref.watch(dayRateProvider(key)).isLoading,
                  amount: Money(Money.unitOf(key.from), key.from),
                  rate: foreign.watchRate(ref, key),
                  onTap: () async {
                    final rate = await showRateDialog(
                      context,
                      currency: key.from,
                      home: key.to,
                    );
                    if (rate == null || !context.mounted) return;
                    foreign.typeRate(key, rate);
                    onRate();
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }
}
