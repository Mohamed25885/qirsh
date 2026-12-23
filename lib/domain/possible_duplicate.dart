import 'entry_item.dart';

/// How far apart two Pending Entries can be: a bank's SMS and its app's
/// notification come minutes apart, two coffees rarely do.
const _pendingApart = 10;

/// Around midnight, how far from a Confirmed Entry of the other day.
const _confirmedApart = 120;

/// The Entry in [others] that [entry], a Pending one, may be a second copy of
/// (ADR 0060), or null: the same money on the same Account, at about the same
/// time. Of two Pending ones only the later is a duplicate of the other. It is
/// only ever flagged, because two real purchases can look the same.
EntryItem? possibleDuplicate(EntryItem entry, Iterable<EntryItem> others) {
  // A friend may well owe the same amount twice.
  if (!entry.pending || entry.isPayback) return null;
  for (final o in others) {
    if (o.id == entry.id || o.isPayback || !_sameMoney(entry, o)) continue;
    final apart = _minutesApart(entry, o);
    final close = apart == null || !o.pending && entry.paidDate == o.paidDate
        ? entry.paidDate == o.paidDate
        : apart.abs() <= (o.pending ? _pendingApart : _confirmedApart);
    if (!close) continue;
    if (!o.pending || _isLater(entry, o, apart)) return o;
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

/// Minutes from [b] to [a]; null when a time isn't known, or was in another
/// time zone.
int? _minutesApart(EntryItem a, EntryItem b) {
  final x = a.localTime, y = b.localTime;
  if (x == null || y == null || x.zone != y.zone) return null;
  int at(EntryItem e) =>
      DateTime.utc(
        e.paidDate.year,
        e.paidDate.month,
        e.paidDate.day,
        e.localTime!.hour,
        e.localTime!.minute,
      ).millisecondsSinceEpoch ~/
      Duration.millisecondsPerMinute;
  return at(a) - at(b);
}

bool _isLater(EntryItem a, EntryItem b, int? apart) =>
    apart == null || apart == 0 ? a.id.compareTo(b.id) > 0 : apart > 0;
