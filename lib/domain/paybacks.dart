import 'bill_split.dart';
import 'entry_item.dart';
import 'money.dart';

/// A Person's Paybacks: those the user waits for, and those that came (ADR
/// 0034). Nothing is netted.
final class PersonPaybacks {
  PersonPaybacks._(this.person);

  final SplitPerson person;
  final open = <EntryItem>[];
  final paid = <EntryItem>[];
}

/// The Paybacks among [pending] and [confirmed] Entries, by Person: who still
/// has to pay comes first.
List<PersonPaybacks> paybacksByPerson(
  Iterable<EntryItem> pending,
  Iterable<EntryItem> confirmed,
) {
  final by = <String, PersonPaybacks>{};
  PersonPaybacks of(EntryItem e) =>
      by[e.person!.id] ??= PersonPaybacks._(e.person!);
  for (final e in pending) {
    if (e.isPayback) of(e).open.add(e);
  }
  for (final e in confirmed) {
    if (e.isPayback) of(e).paid.add(e);
  }
  return [...by.values];
}

/// How many bills [entries] are from.
int billCount(Iterable<EntryItem> entries) =>
    {for (final e in entries) e.billId ?? e.id}.length;

/// What [entries] come to: in [home] first, even when it is nothing, and then
/// in any currency there is no rate for.
List<Money> paybackTotals(Iterable<EntryItem> entries, String home) {
  final sums = {home: 0};
  for (final e in entries) {
    final amount = e.shownIn(home).amount;
    sums.update(
      amount.currency,
      (sum) => sum + amount.minorUnits,
      ifAbsent: () => amount.minorUnits,
    );
  }
  return [for (final e in sums.entries) Money(e.value, e.key)];
}
