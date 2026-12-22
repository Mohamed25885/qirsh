import 'calendar_day.dart';
import 'money.dart';
import 'rate.dart';

/// How often a Goal without a finish line asks for its amount.
enum GoalEvery { week, month }

/// The Trip a Goal is for; null inside while it isn't created yet.
typedef TripLink = ({String? tripId});

/// Something the user saves toward (ADR 0026): an amount by a [date], or the
/// same amount [every] week or month. Its money is in its own Goal Account,
/// [accountId], which also carries its [name].
final class Goal {
  const Goal({
    required this.id,
    required this.name,
    required this.accountId,
    required this.target,
    this.date,
    this.every,
    this.started,
    this.affordable,
    this.parentId,
    this.trip,
    this.askedTripId,
    this.notes = true,
  }) : assert((date == null) != (every == null));

  final String id;
  final String name;
  final String accountId;

  /// The amount to save, or with [every] the amount for each period. May be in
  /// another currency than the Goal Account.
  final Money target;
  final CalendarDay? date;
  final GoalEvery? every;

  /// The day a Goal with [every] was made.
  final CalendarDay? started;

  /// What the user can put in a month, in the target's currency.
  final Money? affordable;

  /// The Account the Goal Account sits under. It may have been deleted since.
  final String? parentId;

  /// Null when it isn't for a Trip.
  final TripLink? trip;

  /// The Trip whose start already asked to use this Goal.
  final String? askedTripId;

  /// Whether it may send notifications (ADR 0054).
  final bool notes;
}

/// A Goal that was used or stopped (ADR 0053).
final class PastGoal {
  const PastGoal({
    required this.id,
    required this.name,
    required this.closed,
    required this.reached,
    required this.every,
    this.amount,
    this.toAccountId,
  });

  final String id;
  final String name;
  final CalendarDay closed;
  final bool reached;
  final GoalEvery? every;

  /// What it held; null when that was nothing, or its Entry was deleted since.
  final Money? amount;

  /// Where that went; null for External.
  final String? toAccountId;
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
    required this.today,
  });

  final Money target;
  final CalendarDay date;

  /// The balance at the start of this month. The needed amount comes from it,
  /// so that stays the same all month.
  final Money start;

  /// What came in this month, less what went out.
  final Money arrived;
  final Money saved;
  final CalendarDay today;

  late final int months = monthsLeft(today, date);
  bool get isLate => months == 0;

  /// In the last month it is all that is left. That is worked out from today,
  /// so a rate that moved since the 1st can't call it done early.
  late final Money needed = switch (months) {
    0 => left,
    1 => _atLeastZero(left.minorUnits + arrived.minorUnits),
    _ => neededMonthly(target, start, months),
  };

  /// What was left to save when the month started; in the last month that is
  /// [needed].
  Money get leftAtStart =>
      months == 1 ? needed : _atLeastZero(target.minorUnits - start.minorUnits);

  /// What is left to save now.
  Money get left => _atLeastZero(target.minorUnits - saved.minorUnits);

  /// What is missing now: this month's rest, or after the date all that is
  /// left. Never more than that.
  Money get short {
    final rest = needed.minorUnits - arrived.minorUnits;
    return isLate || rest > left.minorUnits ? left : _atLeastZero(rest);
  }

  GoalStatus get status => saved.minorUnits >= target.minorUnits
      ? GoalStatus.reached
      : short.minorUnits == 0
      ? GoalStatus.onTrack
      : GoalStatus.behind;

  /// The fixes for a plan that [affordable] a month can't pay for; null when
  /// it can, when the user gave no amount, once Reached and after the date.
  GoalFixes? fixes(Money? affordable) {
    if (affordable == null ||
        affordable.minorUnits <= 0 ||
        isLate ||
        status == GoalStatus.reached ||
        affordable.minorUnits >= needed.minorUnits) {
      return null;
    }
    final a = affordable.minorUnits;
    // Money taken out this month has to come back too.
    final toSave = arrived.minorUnits < 0 ? left : leftAtStart;
    final count = (toSave.minorUnits + a - 1) ~/ a;
    // Only short of the rounding up to a whole unit: it is ready in time.
    if (count <= months) return null;
    final month = today.month - 1 + count - 1;
    final year = today.year + month ~/ 12;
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

/// Money that reached a Goal Account on a day; below zero when it left.
typedef GoalMove = ({CalendarDay day, Money amount});

/// One week or month of a Goal with [Goal.every]. It is checked on its own.
final class GoalPeriod {
  const GoalPeriod(this.first, this.last, this.amount, this.arrived);

  final CalendarDay first;
  final CalendarDay last;
  final Money amount;

  /// What came in, less what went out, in [amount]'s currency; null when there
  /// is no rate to convert it with.
  final Money? arrived;

  bool get isMet => arrived != null && arrived!.minorUnits >= amount.minorUnits;
}

/// A Goal with what its Goal Account holds, in that Account's currency, and
/// how it stands.
final class GoalProgress {
  GoalProgress({
    required this.goal,
    required this.balance,
    required this.start,
    required this.arrived,
    required this.today,
    this.startRate,
    this.rate,
  }) : moves = const [],
       firstWeekday = DateTime.monday,
       rateOn = null;

  /// Of a Goal with [Goal.every]. [rateOn] knows the rate of a day.
  GoalProgress.every({
    required this.goal,
    required this.balance,
    required this.moves,
    required this.today,
    required this.firstWeekday,
    required Rate? Function(CalendarDay day) this.rateOn,
  }) : start = Money(0, balance.currency),
       arrived = Money(0, balance.currency),
       startRate = null,
       rate = rateOn(today);

  final Goal goal;
  final Money balance;

  /// Only with [Goal.every]: every move in or out, and what its weeks and
  /// their rates need.
  final List<GoalMove> moves;
  final int firstWeekday;
  final Rate? Function(CalendarDay day)? rateOn;

  /// The balance when this month started.
  final Money start;

  /// What came in this month, less what went out.
  final Money arrived;
  final CalendarDay today;

  /// To the target's currency: this month's first rate, which keeps the needed
  /// amount fixed, and the latest one. Not used when it is the same currency.
  final Rate? startRate;
  final Rate? rate;

  bool get converted => balance.currency != goal.target.currency;

  /// What it holds, in the target's currency; null without a rate.
  Money? get saved => _toTarget(balance, rate);

  /// Null when there is no rate to convert with. Then it isn't known.
  GoalStatus? get status => goal.every == null
      ? check?.status
      : periods.first.arrived == null
      ? null
      : periods.first.isMet
      ? GoalStatus.onTrack
      : GoalStatus.behind;

  /// What is missing now, in the target's currency.
  Money? get short {
    if (goal.every == null) return check?.short;
    final arrived = periods.first.arrived;
    if (arrived == null) return null;
    final rest = goal.target.minorUnits - arrived.minorUnits;
    return Money(rest < 0 ? 0 : rest, goal.target.currency);
  }

  /// The latest weeks or months of a Goal with [Goal.every], this one first,
  /// back to when it was made or its money began. Empty for the others.
  late final List<GoalPeriod> periods = _periods();

  List<GoalPeriod> _periods() {
    final every = goal.every;
    if (every == null) return const [];
    CalendarDay firstOf(CalendarDay day) => switch (every) {
      GoalEvery.week => day.firstOfWeek(firstWeekday),
      GoalEvery.month => day.firstOfMonth,
    };
    var began = goal.started ?? today;
    for (final m in moves) {
      if (m.day < began) began = m.day;
    }
    final periods = <GoalPeriod>[];
    var first = firstOf(today);
    var last = switch (every) {
      GoalEvery.week => first.plusDays(6),
      GoalEvery.month => first.firstOfNextMonth.plusDays(-1),
    };
    do {
      final sum = moves
          .where((m) => m.day >= first && m.day <= last)
          .fold(0, (sum, m) => sum + m.amount.minorUnits);
      periods.add(
        GoalPeriod(
          first,
          last,
          goal.target,
          _toTarget(
            Money(sum, balance.currency),
            // Its own last rate, so a week that is over stays as it ended.
            converted ? rateOn!(last > today ? today : last) : null,
          ),
        ),
      );
      last = first.plusDays(-1);
      first = firstOf(last);
      // shortcut: a year of months or 12 weeks; page them when someone asks.
    } while (last >= began && periods.length < 12);
    return periods;
  }

  /// Of a Goal by a date only. Null when there is no rate to convert with.
  /// Converted amounts are in whole units, so what is shown and what is decided
  /// are the same.
  late final GoalCheck? check = _check();

  GoalCheck? _check() {
    final date = goal.date;
    if (date == null) return null;
    final from = _toTarget(start, startRate);
    final came = _toTarget(arrived, rate);
    final saved = _toTarget(balance, rate);
    if (from == null || came == null || saved == null) return null;
    return GoalCheck(
      target: goal.target,
      date: date,
      start: from,
      arrived: came,
      saved: saved,
      today: today,
    );
  }

  /// What is short now, in the currency the money is kept in, rounded up to a
  /// whole unit when converted; null when nothing is or it can't be said.
  Money? get shortKept {
    final short = this.short;
    if (short == null || short.minorUnits == 0) return null;
    if (!converted) return short;
    final kept = rate?.inverse().convert(short, balance.currency);
    if (kept == null) return null;
    final unit = Money.unitOf(kept.currency);
    return Money((kept.minorUnits + unit - 1) ~/ unit * unit, kept.currency);
  }

  /// This Goal once [change] (below zero when it leaves) is dated [paid].
  GoalProgress after(Money change, CalendarDay paid) {
    Money plus(Money to, bool counts) =>
        counts ? Money(to.minorUnits + change.minorUnits, to.currency) : to;
    if (goal.every != null) {
      return GoalProgress.every(
        goal: goal,
        balance: plus(balance, true),
        moves: [...moves, (day: paid, amount: change)],
        today: today,
        firstWeekday: firstWeekday,
        rateOn: rateOn!,
      );
    }
    final before = paid < today.firstOfMonth;
    return GoalProgress(
      goal: goal,
      balance: plus(balance, true),
      start: plus(start, before),
      arrived: plus(arrived, !before && paid < today.firstOfNextMonth),
      today: today,
      startRate: startRate,
      rate: rate,
    );
  }

  Money? _toTarget(Money money, Rate? rate) => !converted
      ? money
      : money.minorUnits == 0
      ? Money(0, goal.target.currency)
      : rate?.convert(money, goal.target.currency).rounded;
}
