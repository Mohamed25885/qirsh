import 'entry_item.dart';

/// How far apart two Pending Entries can be: a bank's SMS and its app's
/// notification come minutes apart, two coffees rarely do.
const _pendingApart = 10;

/// How far from a Confirmed Entry: a payment is typed soon after it is made.
const _confirmedApart = 120;

/// The Entry in [others] that [entry], a Pending one, may be a second copy of
/// (ADR 0060), or null: the same money on the same Account, at about the same
/// time. It is only ever flagged, because two real purchases can look the
/// same. Of Pending ones alike the first is never flagged, so that they can't
/// all be dropped.
EntryItem? possibleDuplicate(EntryItem entry, Iterable<EntryItem> others) {
  // A friend may well owe the same amount twice; and an Installment's charge
  // never comes back once dropped (ADR 0050), so its copy is flagged instead.
  if (!entry.pending || entry.isPayback || entry.installmentPlanId != null) {
    return null;
  }
  for (final o in others) {
    if (o.id == entry.id || o.isPayback || !_sameMoney(entry, o)) continue;
    final apart = _minutesApart(entry, o);
    final close = apart == null
        ? entry.paidDate == o.paidDate
        : apart <= (o.pending ? _pendingApart : _confirmedApart);
    if (!close) continue;
    if (!o.pending || o.installmentPlanId != null) return o;
    // Two that Qirsh planned itself, such as two Recurring Rules.
    if (entry.localTime == null && o.localTime == null) continue;
    if (_order(entry).compareTo(_order(o)) > 0) return o;
  }
  return null;
}

bool _sameMoney(EntryItem a, EntryItem b) => a.legs.any(
  (x) => b.legs.any(
    (y) =>
        x.accountId == y.accountId &&
        (x.amount == y.amount ||
            // The same USD, turned into EGP at another rate.
            a.original != null &&
                a.original == b.original &&
                x.amount.minorUnits.sign == y.amount.minorUnits.sign),
  ),
);

/// Minutes between the two; null when a time isn't known, or was in another
/// time zone.
int? _minutesApart(EntryItem a, EntryItem b) {
  final x = a.localTime, y = b.localTime;
  if (x == null || y == null || x.zone != y.zone) return null;
  DateTime at(EntryItem e) => DateTime.utc(
    e.paidDate.year,
    e.paidDate.month,
    e.paidDate.day,
    e.localTime!.hour,
    e.localTime!.minute,
  );
  return at(a).difference(at(b)).inMinutes.abs();
}

/// One order for all of them, whatever is known of each.
String _order(EntryItem e) =>
    '${e.paidDate} ${e.localTime?.clock ?? ''} ${e.id}';
