import 'calendar_day.dart';
import 'entry.dart';
import 'ledger.dart';
import 'money.dart';
import 'rate.dart';

/// One stored Entry as the Entries list needs it: what it is, its Legs and
/// Tags, and the Day's Rate it kept (ADR 0004).
final class EntryItem {
  const EntryItem({
    required this.id,
    required this.type,
    required this.paidDate,
    required this.legs,
    this.categoryId,
    this.refundOfEntryId,
    this.tagIds = const {},
    this.dayRate,
  });

  final String id;
  final EntryType type;
  final CalendarDay paidDate;

  /// The Entry's Legs. External is a missing Leg (ADR 0016).
  final List<LegDraft> legs;
  final String? categoryId;
  final String? refundOfEntryId;
  final Set<String> tagIds;
  final DayRate? dayRate;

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

  /// [amount] in [home] when the Entry kept a rate into it, with the original
  /// underneath; otherwise just [amount].
  ({Money amount, Money? original}) shownIn(String home) {
    final own = amount;
    final rate = dayRate;
    if (own.currency != home && rate != null && rate.to == home) {
      return (amount: rate.rate.convert(own, home), original: own);
    }
    return (amount: own, original: null);
  }

  /// The Entry's type and net Legs in [home], for [CashFlow.of]. One that
  /// kept no rate into [home] stays in its own currency.
  FlowEntry flowIn(String home) {
    final first = legs.first.amount.currency;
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
  const EntryFilter({this.type, this.accountId, this.categoryId, this.tagId});

  final EntryType? type;
  final String? accountId;
  final String? categoryId;
  final String? tagId;

  EntryFilter withType(EntryType? v) => EntryFilter(
    type: v,
    accountId: accountId,
    categoryId: categoryId,
    tagId: tagId,
  );

  EntryFilter withAccount(String? v) => EntryFilter(
    type: type,
    accountId: v,
    categoryId: categoryId,
    tagId: tagId,
  );

  EntryFilter withCategory(String? v) => EntryFilter(
    type: type,
    accountId: accountId,
    categoryId: v,
    tagId: tagId,
  );

  EntryFilter withTag(String? v) => EntryFilter(
    type: type,
    accountId: accountId,
    categoryId: categoryId,
    tagId: v,
  );

  bool matches(EntryItem e) =>
      (type == null || e.type == type) &&
      (accountId == null || e.legs.any((l) => l.accountId == accountId)) &&
      (categoryId == null || e.categoryId == categoryId) &&
      (tagId == null || e.tagIds.contains(tagId));
}
