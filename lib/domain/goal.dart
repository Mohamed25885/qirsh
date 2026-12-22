import 'calendar_day.dart';
import 'money.dart';

/// Something the user saves toward by a date (ADR 0026). Its money is in its
/// own Goal Account, [accountId], which also carries its [name].
final class Goal {
  const Goal({
    required this.id,
    required this.name,
    required this.accountId,
    required this.target,
    required this.date,
    this.affordable,
    this.parentId,
  });

  final String id;
  final String name;
  final String accountId;

  /// May be in another currency than the Goal Account.
  final Money target;
  final CalendarDay date;

  /// What the user can put in a month, in the target's currency.
  final Money? affordable;

  /// The Account the Goal Account sits under. It may have been deleted since.
  final String? parentId;
}

enum GoalStatus { onTrack, behind, reached }

/// How many calendar months are left until [date], counting both this month
/// and its own: December to 22 March is 4. 0 once [date] is over.
int monthsLeft(CalendarDay today, CalendarDay date) => today > date
    ? 0
    : (date.year - today.year) * 12 + date.month - today.month + 1;

/// What each of [months] must bring to get from [start] to [target], rounded
/// up to a whole unit, but never more than all that is left.
Money neededMonthly(Money target, Money start, int months) {
  final left = target.minorUnits - start.minorUnits;
  if (left <= 0) return Money(0, target.currency);
  final whole = Money.unitOf(target.currency) * months;
  final needed = (left + whole - 1) ~/ whole * Money.unitOf(target.currency);
  return Money(needed > left ? left : needed, target.currency);
}

/// The ways to make a plan add up: a later date, or more a month.
typedef GoalFixes = ({
  /// Null when it would be after 2100.
  CalendarDay? date,

  /// How many months it takes at the affordable amount, this one included.
  int months,
  Money monthly,
});

/// Where a Goal stands today. Every amount is in the target's currency.
final class GoalCheck {
  GoalCheck({
    required this.target,
    required this.date,
    required this.start,
    required this.arrived,
    required this.saved,
    required CalendarDay today,
  }) : _today = today;

  final Money target;
  final CalendarDay date;

  /// The balance at the start of this month. The needed amount comes from it,
  /// so that stays the same all month.
  final Money start;

  /// What came in this month, less what went out.
  final Money arrived;
  final Money saved;
  final CalendarDay _today;

  late final int months = monthsLeft(_today, date);
  bool get late => months == 0;
  late final Money needed = late ? left : neededMonthly(target, start, months);

  /// What was left to save when the month started.
  Money get leftAtStart => _atLeastZero(target.minorUnits - start.minorUnits);

  /// What is left to save now.
  Money get left => _atLeastZero(target.minorUnits - saved.minorUnits);

  /// What is missing now: this month's rest, or after the date all that is
  /// left.
  Money get short =>
      late ? left : _atLeastZero(needed.minorUnits - arrived.minorUnits);

  GoalStatus get status => saved.minorUnits >= target.minorUnits
      ? GoalStatus.reached
      : short.minorUnits == 0
      ? GoalStatus.onTrack
      : GoalStatus.behind;

  /// The fixes for a plan that [affordable] a month can't pay for; null when
  /// it can, when the user gave no amount, and after the date.
  GoalFixes? fixes(Money? affordable) {
    if (affordable == null ||
        affordable.minorUnits <= 0 ||
        late ||
        affordable.minorUnits >= needed.minorUnits) {
      return null;
    }
    final a = affordable.minorUnits;
    final count = (leftAtStart.minorUnits + a - 1) ~/ a;
    final month = _today.month - 1 + count - 1;
    final year = _today.year + month ~/ 12;
    return (
      date: year > 2100
          ? null
          : CalendarDay.clamped(year, month % 12 + 1, date.day),
      months: count,
      monthly: needed,
    );
  }

  Money _atLeastZero(int minorUnits) =>
      Money(minorUnits < 0 ? 0 : minorUnits, target.currency);
}
