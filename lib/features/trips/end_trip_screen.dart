import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/account_field_row.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/amount_restyler.dart';
import '../../core/widgets/big_money.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../data/tables.dart' show stableId;
import '../../data/trips_repository.dart';
import '../../domain/account.dart';
import '../../domain/money.dart';
import '../../domain/rate.dart';
import '../../domain/trip.dart';
import '../budgets/budgets_providers.dart';
import '../entries/entries_providers.dart';
import '../entries/rate_dialog.dart';
import 'trip_text.dart';
import 'trips_providers.dart';

Future<void> openEndTrip(BuildContext context, Trip trip) => Navigator.of(
  context,
).push(MotionPageRoute<void>(builder: (_) => EndTripScreen(tripId: trip.id)));

enum _Choice { writeOff, convert, keep }

/// What the user picked for one Cash Wallet.
class _Pick {
  _Choice choice = _Choice.writeOff;

  /// The Account to convert into; null for the first that can take it.
  String? toId;
  final got = TextEditingController();

  /// A rate typed for the Write-off when there was none.
  Rate? rate;
}

/// Ending a Trip (canvas EndTrip, ADR 0047): each Cash Wallet with money left
/// is written off, converted or kept.
class EndTripScreen extends ConsumerStatefulWidget {
  const EndTripScreen({super.key, required this.tripId});

  final String tripId;

  @override
  ConsumerState<EndTripScreen> createState() => _EndTripScreenState();
}

class _EndTripScreenState extends ConsumerState<EndTripScreen> {
  final _picks = <String, _Pick>{};
  bool _saving = false;

  @override
  void dispose() {
    for (final p in _picks.values) {
      p.got.dispose();
    }
    super.dispose();
  }

  _Pick _pick(Account wallet) => _picks[wallet.id] ??= _Pick();

  /// The Cash Wallets and Bank Accounts [wallet] can be exchanged into: those
  /// in another currency, the Default Currency's first. A wallet that is
  /// itself being emptied can't take any.
  List<AccountBalance> _targets(Account wallet) {
    final emptied = {
      for (final b in ref.watch(tripLeftoversProvider(widget.tripId)))
        if (_pick(b.account).choice != _Choice.keep) b.account.id,
    };
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final all = [
      for (final b in ref.watch(balancesProvider).value ?? <AccountBalance>[])
        if (b.account.type != AccountType.creditCard &&
            b.account.currency != wallet.currency &&
            !emptied.contains(b.account.id))
          b,
    ];
    return [
      ...all.where((b) => b.account.currency == home),
      ...all.where((b) => b.account.currency != home),
    ];
  }

  AccountBalance? _target(Account wallet) {
    final targets = _targets(wallet);
    return targets
            .where((b) => b.account.id == _pick(wallet).toId)
            .firstOrNull ??
        targets.firstOrNull;
  }

  /// Changes a pick. What can be converted into may change with it, and an
  /// amount typed in one currency isn't one in another.
  void _change(void Function() change) {
    final wallets = [
      for (final b in ref.read(tripLeftoversProvider(widget.tripId)))
        b.account,
    ];
    final before = {for (final w in wallets) w: _target(w)?.account.currency};
    setState(change);
    for (final w in wallets) {
      if (_target(w)?.account.currency != before[w]) _pick(w).got.clear();
    }
  }

  /// The rate a Write-off of [wallet] is saved at; null when it needs one.
  AsyncValue<DayRate?> _rate(Account wallet, String home) => ref.watch(
    dayRateProvider((
      from: wallet.currency,
      to: home,
      day: ref.watch(currentMonthDayProvider),
    )),
  );

  Money? _got(Account wallet) {
    final to = _target(wallet)?.account;
    final got = to == null
        ? null
        : ref.parseMoney(_pick(wallet).got.text, to.currency);
    return got == null || got.minorUnits <= 0 ? null : got;
  }

  Future<void> _end(Trip trip, List<AccountBalance> cash) async {
    final home = ref.read(settingsProvider).value!.defaultCurrency;
    // Even Other can be deleted (ADR 0018).
    final categories = ref.read(categoriesProvider).value ?? <Category>[];
    final other = stableId('category/other');
    final category = categories.any((c) => c.id == other)
        ? other
        : categories.lastOrNull?.id ?? other;
    final leftovers = <Leftover>[
      for (final (:account, balance: _) in cash)
        ...switch (_pick(account).choice) {
          _Choice.writeOff => [
            WriteOff(
              account.id,
              context.tr('writeOff'),
              categoryId: category,
              dayRate: switch (_pick(account).rate) {
                final rate? => DayRate(rate, home, RateKind.manual),
                null => null,
              },
            ),
          ],
          _Choice.convert => [
            ConvertBack(
              account.id,
              context.tr('kind.exchange'),
              toAccountId: _target(account)!.account.id,
              received: _got(account)!,
            ),
          ],
          _Choice.keep => const <Leftover>[],
        },
    ];
    setState(() => _saving = true);
    final done = await saveOrShowError(
      context,
      () => ref
          .read(tripsRepositoryProvider)
          .end(
            trip.id,
            day: ref.read(currentMonthDayProvider),
            leftovers: leftovers,
          ),
    );
    if (!mounted) return;
    if (done) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = (ref.watch(tripsProvider).value ?? <Trip>[])
        .where((t) => t.id == widget.tripId)
        .firstOrNull;
    final settings = ref.watch(settingsProvider).value;
    if (trip == null || settings == null) return Scaffold(appBar: AppBar());
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall!.copyWith(
      fontSize: 13,
      color: theme.colorScheme.onSurfaceVariant,
    );
    ref.watch(categoriesProvider); // For [_end].
    final today = ref.watch(currentMonthDayProvider);
    final cash = ref.watch(tripLeftoversProvider(trip.id));
    final day = trip.start.daysUntil(today) + 1;
    final ready =
        !_saving &&
        cash.every(
          (b) => switch (_pick(b.account).choice) {
            _Choice.writeOff =>
              _pick(b.account).rate != null ||
                  _rate(b.account, settings.defaultCurrency).value != null,
            _Choice.convert => _got(b.account) != null,
            _Choice.keep => true,
          },
        );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('endNamedTrip', args: [isolate(trip.name)]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge!.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              today > trip.end
                  ? tripDates(context, ref, trip)
                  : [
                      ref.digits(
                        context.tr('tripDayOf', args: ['$day', '${trip.days}']),
                      ),
                      if (today < trip.end) context.tr('endsEarly'),
                    ].join(' · '),
              key: const Key('endTripDay'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: muted,
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              cash.isEmpty
                  ? context.tr('endTripNoCash')
                  : ref.digits(context.plural('endTripCash', cash.length)),
              style: theme.textTheme.bodyLarge!.copyWith(fontSize: 15),
            ),
          ),
          for (final (i, b) in cash.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 16 : 12),
              child: _wallet(trip, b, settings.defaultCurrency, muted),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
            child: Text(
              context.tr(today > trip.end ? 'endTripPastNote' : 'endTripNote'),
              style: muted,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: PillButton(
            key: const Key('endTrip'),
            label: context.tr('endTrip'),
            onPressed: ready ? () => _end(trip, cash) : null,
          ),
        ),
      ),
    );
  }

  Widget _wallet(Trip trip, AccountBalance b, String home, TextStyle muted) {
    final theme = Theme.of(context);
    final wallet = b.account;
    final pick = _pick(wallet);
    final today = ref.watch(currentMonthDayProvider);
    String line(Money m) => moneyShortLine(
      m,
      Localizations.localeOf(context).toLanguageTag(),
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    // Worth what the Write-off will be: at its own Day's Rate first.
    final own = trip.budget.currency;
    final looked = _rate(wallet, home);
    final rate = pick.rate ?? looked.value?.rate;
    final inHome = rate?.convert(b.balance, home);
    final Money? inOwn;
    if (wallet.currency == own) {
      inOwn = b.balance;
    } else if (inHome == null || own == home) {
      inOwn = inHome;
    } else {
      inOwn = ref
          .watch(dayRateProvider((from: home, to: own, day: today)))
          .value
          ?.rate
          .convert(inHome, own);
    }
    final about = wallet.currency == own ? inHome : inOwn;
    final targets = _targets(wallet);
    final to = _target(wallet);
    void choose(_Choice choice) => _change(() => pick.choice = choice);

    return Container(
      key: Key('leftover.${wallet.id}'),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Row(
              spacing: 12,
              children: [
                Icon(
                  accountIcon(wallet.type),
                  size: 22,
                  color: theme.colorScheme.primary,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${wallet.name ?? context.tr('cashWallet')} · '
                        '${wallet.currency}',
                        style: muted,
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: BigMoney(b.balance, size: 28),
                      ),
                    ],
                  ),
                ),
                if (about != null)
                  Text('≈ ${line(about.rounded)}', style: muted),
              ],
            ),
          ),
          _Option(
            key: Key('writeOff.${wallet.id}'),
            title: context.tr('writeOff'),
            note: context.tr(
              'writeOffNote',
              args: [
                line(
                  inOwn == null || wallet.currency == own
                      ? b.balance
                      : inOwn.rounded,
                ),
              ],
            ),
            selected: pick.choice == _Choice.writeOff,
            onTap: () => choose(_Choice.writeOff),
          ),
          if (pick.choice == _Choice.writeOff &&
              !looked.isLoading &&
              looked.value == null)
            _NoRateRow(
              key: Key('writeOffRate.${wallet.id}'),
              currency: wallet.currency,
              home: home,
              rate: pick.rate,
              onRate: (rate) => setState(() => pick.rate = rate),
            ),
          _Option(
            key: Key('convert.${wallet.id}'),
            title: context.tr('convertBack'),
            note: context.tr(
              targets.isEmpty ? 'convertBackNone' : 'convertBackNote',
            ),
            selected: pick.choice == _Choice.convert,
            onTap: targets.isEmpty ? null : () => choose(_Choice.convert),
          ),
          if (pick.choice == _Choice.convert && to != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  AccountFieldRow(
                    key: Key('convertTo.${wallet.id}'),
                    caption: context.tr('to'),
                    icon: accountIcon(to.account.type),
                    name: accountPickerName(context, to.account),
                    balance: to.balance,
                    onTap: () async {
                      final picked = await showAccountSheet(
                        context,
                        selectedId: to.account.id,
                        entries: [
                          for (final t in targets)
                            AccountSheetEntry(
                              account: t.account,
                              balance: t.balance,
                            ),
                        ],
                      );
                      if (picked != null && mounted) {
                        _change(() => pick.toId = picked);
                      }
                    },
                  ),
                  CaptionedField(
                    caption: context.tr('whatYouGot'),
                    child: AmountRestyler(
                      controller: pick.got,
                      currency: to.account.currency,
                      onRestyled: () => setState(() {}),
                      child: TextField(
                        key: Key('got.${wallet.id}'),
                        controller: pick.got,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          ref.moneyFormatter(to.account.currency),
                        ],
                        textDirection: TextDirection.ltr,
                        textAlign: numberAlign(context),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          prefixText: '${to.account.currency} ',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          _Option(
            key: Key('keep.${wallet.id}'),
            title: context.tr('keepCash'),
            note: context.tr('keepCashNote'),
            selected: pick.choice == _Choice.keep,
            onTap: () => choose(_Choice.keep),
          ),
        ],
      ),
    );
  }
}

/// With no Day's Rate to hand: what is missing, and the way to type one.
class _NoRateRow extends ConsumerWidget {
  const _NoRateRow({
    super.key,
    required this.currency,
    required this.home,
    required this.rate,
    required this.onRate,
  });

  final String currency;
  final String home;
  final Rate? rate;
  final ValueChanged<Rate> onRate;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Row(
      children: [
        Expanded(
          child: Text(
            rate == null
                ? context.tr('rateMissing')
                : rateLine(currency, rate!, home, digits: ref.digits),
          ),
        ),
        TextButton(
          onPressed: () async {
            final typed = await showRateDialog(
              context,
              currency: currency,
              home: home,
            );
            if (typed != null) onRate(typed);
          },
          child: Text(context.tr('typeARate')),
        ),
      ],
    ),
  );
}

/// One of the three things that can happen to a wallet's money.
class _Option extends StatelessWidget {
  const _Option({
    super.key,
    required this.title,
    required this.note,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String note;
  final bool selected;

  /// Null when it can't be picked.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shape = BorderRadius.circular(16);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: onTap != null,
      child: Material(
        color: selected ? scheme.secondaryContainer : Colors.transparent,
        borderRadius: shape,
        child: InkWell(
          borderRadius: shape,
          onTap: onTap,
          child: Opacity(
            opacity: onTap == null ? 0.5 : 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? scheme.primary : scheme.outline,
                        width: selected ? 6 : 2,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.bodyLarge!.copyWith(
                            fontSize: 15,
                            fontWeight: selected ? FontWeight.w600 : null,
                          ),
                        ),
                        Text(
                          note,
                          style: theme.textTheme.bodySmall!.copyWith(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
