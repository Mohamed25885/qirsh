import 'bill_split.dart' show SplitPerson;
import 'calendar_day.dart';
import 'coverage.dart';
import 'entry.dart';
import 'ledger.dart';
import 'local_time.dart';
import 'money.dart';
import 'rate.dart';

/// One stored Entry as the Entries list needs it: what it is, its Legs and
/// Tags, and the Day's Rate it kept (ADR 0004).
final class EntryItem {
  const EntryItem({
    required this.id,
    required this.title,
    required this.type,
    required this.paidDate,
    required this.legs,
    this.categoryId,
    this.refundOfEntryId,
    this.description,
    this.tagIds = const {},
    this.localTime,
    this.dayRate,
    this.original,
    this.originalRate,
    this.coverage,
    this.tripId,
    this.oneOff = false,
    this.pending = false,
    this.estimated = false,
    this.debitCardId,
    this.installmentPlanId,
    this.installmentIndex,
    this.person,
    this.billId,
    this.deletedAt,
  });

  final String id;

  /// What the Entry is called, never empty (ADR 0027).
  final String title;

  /// The optional longer note.
  final String? description;
  final EntryType type;
  final CalendarDay paidDate;

  /// The time and time zone it happened in, when known (ADR 0012).
  final LocalTime? localTime;

  /// The Entry's Legs. External is a missing Leg (ADR 0016).
  final List<LegDraft> legs;
  final String? categoryId;
  final String? refundOfEntryId;
  final Set<String> tagIds;
  final DayRate? dayRate;

  /// What was really paid, when that is in another currency than the Account
  /// (ADR 0025), and the rate that turned it into the Leg. Both or neither.
  final Money? original;
  final DayRate? originalRate;

  /// The amount the user edits: what was really paid.
  Money get paid => original ?? amount;

  /// The Trip it is on, and whether it is a One-off there (ADR 0045).
  final String? tripId;
  final bool oneOff;

  /// The days an Expense is for, if more than its Paid Date.
  final Coverage? coverage;

  /// Whether it still waits in the Inbox (ADR 0022).
  final bool pending;

  /// A Pending Entry whose amount is a guess: Confirm asks for the real one
  /// (ADR 0023).
  final bool estimated;

  /// The Debit Card an Expense was paid with, if the user said. It may be
  /// one since deleted: the row then shows nothing.
  final String? debitCardId;

  /// The Installment Plan and Installment (0-based) a Pending payment is for
  /// (ADR 0038); null on every other Entry.
  final String? installmentPlanId;
  final int? installmentIndex;

  /// Who a Transfer with External is for: their share of a bill the user
  /// paid, or their Payback (ADR 0034); null on every other Entry.
  final SplitPerson? person;

  /// What the Entries of one Bill Split have in common.
  final String? billId;

  /// Money a Person owes the user, or has paid back.
  bool get isPayback =>
      person != null && legs.every((l) => l.amount.minorUnits > 0);

  /// When a deleted Entry was deleted (its delete marker's time); null for a
  /// live one.
  final DateTime? deletedAt;

  /// [amount] spread over the Coverage, or null with none (ADR 0020).
  List<DaySpread>? get spread => coverage?.spread(amount);

  /// Income and a Refund raise a balance; the list shows them with a plus.
  bool get raisesBalance =>
      type == EntryType.income || type == EntryType.refund;

  /// The money the Entry is about, never negative: what was spent, earned or
  /// moved. An Exchange shows what was sent.
  Money get amount {
    final leg = switch (type) {
      EntryType.exchange => legs.firstWhere((l) => l.amount.minorUnits < 0),
      EntryType.transfer || EntryType.cardPayment => legs.firstWhere(
        (l) => l.amount.minorUnits > 0,
        orElse: () => legs.first,
      ),
      _ => legs.first,
    };
    return leg.amount.minorUnits < 0 ? -leg.amount : leg.amount;
  }

  /// [amount] in [home] when the Entry kept a rate into it, with what was
  /// really paid underneath when that was another currency; otherwise just
  /// [amount].
  ({Money amount, Money? original}) shownIn(String home) {
    final own = amount;
    // Paid in [home] itself: that is the amount, and no rate comes into it.
    // What the Account was charged says more underneath.
    if (original?.currency == home) return (amount: original!, original: own);
    final rate = dayRate;
    if (own.currency != home && rate != null && rate.to == home) {
      return (amount: rate.rate.convert(own, home), original: original ?? own);
    }
    return (amount: own, original: original);
  }

  /// The Entry's type and net Legs in [home], for [CashFlow.of]. One that
  /// kept no rate into [home] stays in its own currency.
  FlowEntry flowIn(String home) {
    final leg = legs.first.amount;
    if (original?.currency == home) {
      return (type: type, net: leg.minorUnits < 0 ? -original! : original!);
    }
    final first = leg.currency;
    var net = Money(
      legs
          .where((l) => l.amount.currency == first)
          .fold(0, (sum, l) => sum + l.amount.minorUnits),
      first,
    );
    final rate = dayRate;
    if (first != home && rate != null && rate.to == home) {
      net = rate.rate.convert(net, home);
    }
    return (type: type, net: net);
  }
}

/// Which Entries the list shows. A null field matches everything. The search
/// text needs names, so the screen applies it itself.
final class EntryFilter {
  const EntryFilter({
    this.type,
    this.accountId,
    this.categoryId,
    this.tagId,
    this.tripId,
  });

  final EntryType? type;
  final String? accountId;
  final String? categoryId;
  final String? tagId;
  final String? tripId;

  /// A copy with the fields given changed. A field is a function, so it can
  /// be set to null to clear it: `copyWith(type: () => null)`.
  EntryFilter copyWith({
    EntryType? Function()? type,
    String? Function()? accountId,
    String? Function()? categoryId,
    String? Function()? tagId,
    String? Function()? tripId,
  }) => EntryFilter(
    type: type == null ? this.type : type(),
    accountId: accountId == null ? this.accountId : accountId(),
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    tagId: tagId == null ? this.tagId : tagId(),
    tripId: tripId == null ? this.tripId : tripId(),
  );

  bool matches(EntryItem e) =>
      (type == null || e.type == type) &&
      (accountId == null || e.legs.any((l) => l.accountId == accountId)) &&
      (categoryId == null || e.categoryId == categoryId) &&
      (tagId == null || e.tagIds.contains(tagId)) &&
      (tripId == null || e.tripId == tripId);
}

/// The payment of [amount] a reversal most likely cancels: the newest Expense
/// or withdrawal of that amount in the month up to [by], in [accountId] when it is known.
EntryItem? paymentLike(
  Iterable<EntryItem> entries,
  Money amount, {
  required CalendarDay by,
  String? accountId,
}) {
  EntryItem? newest;
  for (final e in entries) {
    final legs = e.legs.where(
      (l) => accountId == null || l.accountId == accountId,
    );
    final paid = e.type == EntryType.expense
        ? e.paid == amount && legs.isNotEmpty
        : e.type == EntryType.transfer && legs.any((l) => l.amount == -amount);
    if (!paid ||
        e.paidDate > by ||
        e.paidDate < by.plusDays(-31)) {
      continue;
    }
    if (newest == null || e.paidDate > newest.paidDate) newest = e;
  }
  return newest;
}
