import 'calendar_day.dart';
import 'coverage.dart';
import 'entry.dart';
import 'money.dart';

/// Which day an Expense counts on in a report (ADR 0001): the day it was paid,
/// or the days it is for.
enum ReportGrouping { paidDate, coverage }

/// One Entry as a report needs it, its [net] change to the Accounts already
/// in the report's currency.
final class ReportEntry {
  const ReportEntry({
    required this.type,
    required this.paidDate,
    required this.net,
    this.categoryId,
    this.forDay,
    this.coverage,
    this.approximate = false,
  });

  final EntryType type;
  final CalendarDay paidDate;

  /// Null when no rate into the report's currency is known.
  final Money? net;

  /// A linked Refund has its Expense's Category, and its Expense's Paid Date
  /// as [forDay] and [coverage]: it takes away from what the Expense was for.
  final String? categoryId;
  final CalendarDay? forDay;
  final Coverage? coverage;

  /// Whether [net] took a second rate, today's.
  final bool approximate;

  /// Spending is what budgets call it: Expenses and Installments, less
  /// Refunds. Transfers and Exchanges never are.
  bool get isSpending => switch (type) {
    EntryType.expense || EntryType.installment || EntryType.refund => true,
    _ => false,
  };

  /// What was spent from [from] up to, not including, [before]; below zero
  /// for a Refund.
  int _spentIn(ReportGrouping by, CalendarDay from, CalendarDay before) {
    bool within(CalendarDay d) => from <= d && d < before;
    final spent = -net!;
    if (by == ReportGrouping.paidDate) {
      return within(paidDate) ? spent.minorUnits : 0;
    }
    final coverage = this.coverage;
    if (coverage == null) {
      return within(forDay ?? paidDate) ? spent.minorUnits : 0;
    }
    return coverage
        .spreadSigned(spent)
        .where((d) => within(d.day))
        .fold(0, (sum, d) => sum + d.share.minorUnits);
  }

  /// The first and last day it counts on, however reports are grouped.
  (CalendarDay, CalendarDay) get days {
    final covered = coverage?.covered;
    final first = covered?.first ?? forDay ?? paidDate;
    final last = covered?.last ?? forDay ?? paidDate;
    return (
      first < paidDate ? first : paidDate,
      last < paidDate ? paidDate : last,
    );
  }

  /// Whether any of it falls in the period, for one with no known rate.
  bool _touches(ReportGrouping by, CalendarDay from, CalendarDay before) {
    final coverage = this.coverage;
    if (by == ReportGrouping.coverage && coverage != null) {
      return coverage.covered.any((d) => from <= d && d < before);
    }
    final day = by == ReportGrouping.coverage ? forDay ?? paidDate : paidDate;
    return from <= day && day < before;
  }
}

/// What a row of [CategoryReport] is for: a Category (its id null for none),
/// or all Installments, which have no Category (ADR 0038).
typedef SpendingKind = ({String? categoryId, bool installments});

/// A month's spending by Category. The rows always add up to [total].
final class CategoryReport {
  CategoryReport._(this.total, this.rows, this.uncounted, this.approximate);

  factory CategoryReport.of(
    Iterable<ReportEntry> entries, {
    required String currency,
    required CalendarDay month,
    required ReportGrouping by,
  }) {
    final from = month.firstOfMonth, before = month.firstOfNextMonth;
    final sums = <SpendingKind, int>{};
    var uncounted = 0;
    var approximate = false;
    for (final e in entries) {
      if (!e.isSpending || !e._touches(by, from, before)) continue;
      if (e.net == null) {
        uncounted++;
        continue;
      }
      approximate = approximate || e.approximate;
      final kind = (
        categoryId: e.categoryId,
        installments: e.type == EntryType.installment,
      );
      sums[kind] = (sums[kind] ?? 0) + e._spentIn(by, from, before);
    }
    final rows = [
      for (final MapEntry(:key, :value) in sums.entries)
        if (value != 0) (kind: key, amount: Money(value, currency)),
    ]..sort((a, b) => b.amount.minorUnits - a.amount.minorUnits);
    return CategoryReport._(
      Money(rows.fold(0, (sum, r) => sum + r.amount.minorUnits), currency),
      rows,
      uncounted,
      approximate,
    );
  }

  final Money total;

  /// The largest first; one is below zero when more was refunded than spent.
  final List<({SpendingKind kind, Money amount})> rows;

  /// Entries left out because no rate into the currency is known.
  final int uncounted;
  final bool approximate;

  /// The part of all spending [amount] is, in whole percent; 0 for money back.
  int percentOf(Money amount) {
    final all = rows.fold(
      0,
      (sum, r) => r.amount.minorUnits > 0 ? sum + r.amount.minorUnits : sum,
    );
    return amount.minorUnits <= 0 ? 0 : (amount.minorUnits * 100 / all).round();
  }
}

/// One month's money in, money out and External inflows, which are never
/// Income.
typedef MonthFlow = ({
  CalendarDay month,
  Money income,
  Money out,
  Money externalIn,
});

/// The [count] months up to and including [last]'s, the earliest first.
List<CalendarDay> monthsUpTo(CalendarDay last, int count) {
  final months = <CalendarDay>[last.firstOfMonth];
  while (months.length < count) {
    months.insert(0, months.first.plusDays(-1).firstOfMonth);
  }
  return months;
}

/// Money in and out, month by month.
final class FlowReport {
  FlowReport._(this.months, this.uncounted, this.approximate);

  /// [by] says which days an Expense counts on; money in always counts when
  /// it came.
  factory FlowReport.of(
    Iterable<ReportEntry> entries, {
    required String currency,
    required List<CalendarDay> months,
    required ReportGrouping by,
  }) {
    final from = months.first, before = months.last.firstOfNextMonth;
    var uncounted = 0;
    var approximate = false;
    final counted = <ReportEntry>[];
    for (final e in entries) {
      final byCoverage = e.isSpending ? by : ReportGrouping.paidDate;
      if (e.type == EntryType.exchange ||
          !e._touches(byCoverage, from, before)) {
        continue;
      }
      if (e.net == null) {
        uncounted++;
        continue;
      }
      approximate = approximate || e.approximate;
      counted.add(e);
    }
    return FlowReport._(
      [for (final m in months) _month(counted, currency, m, by)],
      uncounted,
      approximate,
    );
  }

  static MonthFlow _month(
    List<ReportEntry> entries,
    String currency,
    CalendarDay month,
    ReportGrouping by,
  ) {
    final before = month.firstOfNextMonth;
    var income = 0, out = 0, external = 0;
    for (final e in entries) {
      final net = e.net!.minorUnits;
      if (e.isSpending) {
        out += e._spentIn(by, month, before);
      } else if (month <= e.paidDate && e.paidDate < before) {
        if (e.type == EntryType.income) {
          income += net;
        } else if (net > 0) {
          // Between Accounts a Transfer nets to zero; above it, the money
          // came from External.
          external += net;
        }
      }
    }
    return (
      month: month,
      income: Money(income, currency),
      out: Money(out, currency),
      externalIn: Money(external, currency),
    );
  }

  final List<MonthFlow> months;

  /// Entries left out because no rate into the currency is known, each
  /// counted once however many months it is spread over.
  final int uncounted;
  final bool approximate;
}

/// Money that a Transfer or Exchange moved into a Goal Account, below zero
/// when it left, in the report's currency; null without a known rate.
typedef GoalFlow = ({
  String entryId,
  String accountId,
  CalendarDay day,
  Money? amount,
  bool approximate,
});

/// What a month put into Goals, less what was taken out, by Paid Date. It is
/// never spending or Income (ADR 0026). The rows add up to [total].
final class GoalsReport {
  GoalsReport._(this.total, this.rows, this.uncounted, this.approximate);

  factory GoalsReport.of(
    Iterable<GoalFlow> flows, {
    required String currency,
    required CalendarDay month,
  }) {
    final sums = <String, int>{};
    final uncounted = <String>{};
    var approximate = false;
    for (final f in flows) {
      if (f.day.firstOfMonth != month.firstOfMonth) continue;
      if (f.amount case final amount?) {
        sums[f.accountId] = (sums[f.accountId] ?? 0) + amount.minorUnits;
        approximate = approximate || f.approximate;
      } else {
        uncounted.add(f.entryId);
      }
    }
    final rows = [
      for (final MapEntry(:key, :value) in sums.entries)
        (accountId: key, amount: Money(value, currency)),
    ]..sort((a, b) => b.amount.minorUnits - a.amount.minorUnits);
    return GoalsReport._(
      Money(rows.fold(0, (sum, r) => sum + r.amount.minorUnits), currency),
      rows,
      uncounted.length,
      approximate,
    );
  }

  final Money total;

  /// By Goal Account, the largest first.
  final List<({String accountId, Money amount})> rows;

  /// Entries left out because no rate into the currency is known.
  final int uncounted;
  final bool approximate;
}

/// The balance at the end of each of [months], from what it is [now] less
/// every change after. The month with [today] in it, or a later one, is
/// [now] itself, so the line ends at the balance the Accounts tab shows.
List<Money> monthEndBalances({
  required Money now,
  required Iterable<({CalendarDay day, int change})> changes,
  required List<CalendarDay> months,
  required CalendarDay today,
}) => [
  for (final month in months)
    today < month.firstOfNextMonth
        ? now
        : Money(
            changes
                .where((c) => month.firstOfNextMonth <= c.day)
                .fold(now.minorUnits, (sum, c) => sum - c.change),
            now.currency,
          ),
];
