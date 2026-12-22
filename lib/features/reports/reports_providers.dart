import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../data/rates_repository.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry_item.dart';
import '../../domain/installment_plan.dart';
import '../../domain/ledger.dart';
import '../../domain/money.dart';
import '../../domain/rate.dart';
import '../../domain/report.dart';
import '../budgets/budgets_providers.dart';
import '../entries/entries_providers.dart';
import '../installments/installments_providers.dart';

/// How many months the in-and-out bars and the balance line cover.
const reportMonths = 6;

/// How the Reports tab groups Expenses, kept while the app is open.
class ReportGroupingNotifier extends Notifier<ReportGrouping> {
  @override
  ReportGrouping build() => ReportGrouping.paidDate;

  void set(ReportGrouping by) => state = by;
}

final reportGroupingProvider =
    NotifierProvider<ReportGroupingNotifier, ReportGrouping>(
      ReportGroupingNotifier.new,
    );

/// The month the Reports tab shows, by its first day: this month until the
/// user moves, and again when the month changes.
class ReportMonthNotifier extends Notifier<CalendarDay> {
  @override
  CalendarDay build() =>
      ref.watch(currentMonthDayProvider.select((d) => d.firstOfMonth));

  void set(CalendarDay month) => state = month.firstOfMonth;
}

final reportMonthProvider = NotifierProvider<ReportMonthNotifier, CalendarDay>(
  ReportMonthNotifier.new,
);

/// The first and last month with anything in them, this one included, so the
/// user can't leaf into nothing. Days paid ahead count by Coverage.
final reportRangeProvider = Provider<({CalendarDay first, CalendarDay last})>((
  ref,
) {
  var first = ref.watch(currentMonthDayProvider).firstOfMonth;
  var last = first;
  for (final e
      in ref.watch(reportEntriesProvider).value?.entries ?? <ReportEntry>[]) {
    final (from, to) = e.days;
    if (from < first) first = from.firstOfMonth;
    if (last < to.firstOfMonth) last = to.firstOfMonth;
  }
  return (first: first, last: last);
});

typedef ReportEntries = ({
  String currency,
  List<ReportEntry> entries,
  List<GoalFlow> goals,
});

/// The names of all Goal Accounts by id, those of Past Goals too.
final goalAccountNamesProvider = StreamProvider<Map<String, String>>(
  (ref) => ref.watch(goalsRepositoryProvider).watchAccountNames(),
);

/// Every Confirmed Entry in the Default Currency, converted as Home's totals
/// are: what was paid in it, else the Entry's own Day's Rate, else a second
/// step at the latest rate (ADR 0017). The currency comes with them: while it
/// changes, amounts in the old one are never shown as the new one.
final reportEntriesProvider = FutureProvider<ReportEntries?>((ref) async {
  final currency = ref.watch(settingsProvider).value?.defaultCurrency;
  if (currency == null) return null;
  final entries = await ref.watch(entryItemsProvider.future);
  final rates = ref.watch(ratesRepositoryProvider);
  final byId = {for (final e in entries) e.id: e};
  final hops = <String, RateLookup?>{};
  final result = <ReportEntry>[];
  final goalAccounts = await ref.watch(goalAccountNamesProvider.future);
  final goals = <GoalFlow>[];

  /// [money] at the latest rate.
  Future<Money?> atLatest(Money money) async {
    final from = money.currency;
    if (!hops.containsKey(from)) {
      hops[from] = await rates.latest(from, currency);
    }
    return hops[from]?.rate.convert(money, currency);
  }

  /// [net] by its Entry's own [rate], then at the latest one if that led to
  /// another currency.
  Future<({Money? net, bool approximate})> convert(
    Money net,
    DayRate? rate,
  ) async {
    if (net.currency == currency || net.minorUnits == 0) {
      return (net: Money(net.minorUnits, currency), approximate: false);
    }
    if (rate == null) return (net: null, approximate: false);
    final there = rate.rate.convert(net, rate.to);
    if (rate.to == currency) return (net: there, approximate: false);
    final here = await atLatest(there);
    return (net: here, approximate: here != null);
  }

  /// What [leg] of [e] moved. The other side of an Exchange says it exactly
  /// when that is in the report's currency.
  Future<({Money? net, bool approximate})> moved(
    EntryItem e,
    LegDraft leg,
  ) async {
    if (leg.amount.currency == currency) {
      return (net: leg.amount, approximate: false);
    }
    for (final other in e.legs) {
      if (other.amount.currency == currency) {
        return (net: -other.amount, approximate: false);
      }
    }
    // The Entry's rate is for its first Leg's currency.
    if (e.dayRate != null &&
        leg.amount.currency == e.legs.first.amount.currency) {
      return convert(leg.amount, e.dayRate);
    }
    final here = await atLatest(leg.amount);
    return (net: here, approximate: here != null);
  }

  for (final e in entries) {
    final (:net, :approximate) = await convert(
      e.flowIn(currency).net,
      e.dayRate,
    );
    for (final leg in e.legs) {
      if (!goalAccounts.containsKey(leg.accountId)) continue;
      final m = await moved(e, leg);
      goals.add((
        accountId: leg.accountId,
        day: e.paidDate,
        amount: m.net,
        approximate: m.approximate,
      ));
    }
    final source = byId[e.refundOfEntryId];
    result.add(
      ReportEntry(
        type: e.type,
        paidDate: e.paidDate,
        net: net,
        categoryId: source?.categoryId ?? e.categoryId,
        forDay: source?.paidDate,
        coverage: source == null ? e.coverage : source.coverage,
        approximate: approximate,
      ),
    );
  }
  return (currency: currency, entries: result, goals: goals);
});

/// The shown month's spending by Category.
final categoryReportProvider = Provider<CategoryReport?>((ref) {
  final all = ref.watch(reportEntriesProvider).value;
  return all == null
      ? null
      : CategoryReport.of(
          all.entries,
          currency: all.currency,
          month: ref.watch(reportMonthProvider),
          by: ref.watch(reportGroupingProvider),
        );
});

/// What the shown month put into Goals.
final goalsReportProvider = Provider<GoalsReport?>((ref) {
  final all = ref.watch(reportEntriesProvider).value;
  return all == null
      ? null
      : GoalsReport.of(
          all.goals,
          currency: all.currency,
          month: ref.watch(reportMonthProvider),
        );
});

/// Money in and out of the months up to the shown one.
final monthFlowsProvider = Provider<FlowReport?>((ref) {
  final all = ref.watch(reportEntriesProvider).value;
  return all == null
      ? null
      : FlowReport.of(
          all.entries,
          currency: all.currency,
          months: monthsUpTo(ref.watch(reportMonthProvider), reportMonths),
          by: ref.watch(reportGroupingProvider),
        );
});

/// One Account's balance at the end of each of those months, by Account id.
/// An Account has no date of its own, so its opening balance counts from the
/// start.
final accountBalancesOverTimeProvider =
    Provider.family<List<({CalendarDay month, Money balance})>, String>((
      ref,
      accountId,
    ) {
      final now = (ref.watch(balancesProvider).value ?? <AccountBalance>[])
          .where((b) => b.account.id == accountId)
          .firstOrNull;
      final entries = ref.watch(entryItemsProvider).value;
      if (now == null || entries == null) return const [];
      final months = monthsUpTo(ref.watch(reportMonthProvider), reportMonths);
      final balances = monthEndBalances(
        now: now.balance,
        changes: [
          for (final e in entries)
            for (final l in e.legs)
              if (l.accountId == accountId)
                (day: e.paidDate, change: l.amount.minorUnits),
        ],
        months: months,
        today: ref.watch(currentMonthDayProvider),
      );
      return [
        for (final (i, month) in months.indexed)
          (month: month, balance: balances[i]),
      ];
    });

/// What a Credit Card owes today, and the Installment Plans charged to it,
/// which are owed on top (ADR 0038).
typedef CardOwed = ({
  AccountBalance card,
  Money owed,
  CalendarDay due,
  List<({InstallmentPlan plan, Money owed})> plans,
});

/// Every Credit Card that owes something, itself or on a plan.
final cardsOwedProvider = Provider<List<CardOwed>>((ref) {
  final today = ref.watch(currentMonthDayProvider);
  final plans = ref.watch(installmentPlansProvider).value ?? const [];
  final planOwed = ref.watch(plansOwedProvider);
  final cards = <CardOwed>[];
  for (final b in ref.watch(balancesProvider).value ?? <AccountBalance>[]) {
    if (b.account.type != AccountType.creditCard) continue;
    final own = [
      for (final p in plans)
        if (p.accountId == b.account.id)
          if (planOwed[p.id] case final owed? when owed.minorUnits > 0)
            (plan: p, owed: owed),
    ];
    final owed = b.balance.minorUnits < 0
        ? -b.balance
        : Money(0, b.balance.currency);
    if (owed.minorUnits == 0 && own.isEmpty) continue;
    cards.add((
      card: b,
      owed: owed,
      due: today.nextDayOfMonth(b.account.dueDay!),
      plans: own,
    ));
  }
  return cards;
});
